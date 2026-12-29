#!/usr/bin/env ruby

require 'json'
require 'open3'
require 'securerandom'

def simctl(*arguments)
  output, error, status = Open3.capture3('xcrun', 'simctl', *arguments)
  abort("::error::simctl #{arguments.join(' ')} failed: #{error}") unless status.success?
  output
end

def capture_device_list(arguments)
  command = ['xcrun', 'simctl', *arguments]
  return Open3.capture3(*command) unless block_given?

  # A stalled CoreSimulator lookup must not delay test cancellation or cleanup.
  Open3.popen3(*command, pgroup: true) do |input, output, error, child|
    input.close
    readers = [output, error].map { |stream| Thread.new { stream.read } }
    until child.join(0.25)
      next unless yield

      stop_process_group(child)
      break
    end
    [*readers.map(&:value), child.value]
  end
end

def owned_simulators(state_path, failures, clones_only: false, &cancelled)
  state = JSON.parse(File.read(state_path))
  name = state.fetch('name')
  abort('::error::Invalid simulator ownership state.') unless name.match?(/\AOpenSwiftUI-[0-9a-f-]{36}\z/)
  clone_name = /\AClone \d+ of #{Regexp.escape(name)}\z/

  # Xcode keeps parallel workers in a separate device set.
  sets = [['--set', 'testing']]
  sets << [] unless clones_only
  sets.flat_map do |device_set|
    arguments = [*device_set, 'list', 'devices', '--json']
    output, error, status = capture_device_list(arguments, &cancelled)
    unless status.success?
      # The testing set may not exist before the first parallel test run.
      if device_set.empty? || error.lines.none? { |line| line.start_with?('Provided set path does not exist: ') }
        failures << "simctl #{arguments.join(' ')} failed: #{error}"
      end
      next []
    end
    begin
      devices = JSON.parse(output).fetch('devices').fetch(state.fetch('runtime'), [])
    rescue JSON::ParserError, KeyError => error
      failures << "Invalid simulator list: #{error.message}"
      next []
    end
    devices.select do |device|
      clone_name.match?(device.fetch('name')) || (!clones_only && device.fetch('name') == name)
    end.map { |device| [device_set, device] }
  end
end

def stop_process_group(child)
  return if child.join(0)

  Process.kill('TERM', -child.pid)
  Process.kill('KILL', -child.pid) unless child.join(2)
  child.join
rescue Errno::ESRCH
  child.join
end

def worker_services(simslim, keep)
  output, status = Open3.capture2(simslim, 'profiles', '--json')
  return [] unless status.success?

  categories = JSON.parse(output)
  return [] unless categories.is_a?(Array) && categories.all? { |item| item.is_a?(Hash) && item['labels'].is_a?(Array) }

  categories.flat_map { |item| item.fetch('labels') }.uniq - keep
rescue SystemCallError, JSON::ParserError
  []
end

def finish_simslim(udid, child)
  if child.join(0)
    if child.value.success?
      warn "SimSlim completed for #{udid}."
    else
      warn "::warning::SimSlim failed for #{udid}."
    end
  else
    stop_process_group(child)
    warn "SimSlim stopped before completion for #{udid}."
  end
end

command, state_path, destination = ARGV
simslim = ENV['OPENSWIFTUI_SIMSLIM_BIN']
# Xcode uses swcutil to collect Shared Web Credentials diagnostics on failure.
keep = %w[com.apple.swcd]
case command
when 'create'
  abort('::error::Simulator state already exists.') if File.exist?(state_path)
  fields = destination.split(',').to_h { |field| field.strip.split('=', 2) }
  unless fields.keys.sort == %w[OS name platform] && fields['platform'] == 'iOS Simulator' && fields['OS'].match?(/\A\d+(?:\.\d+){1,2}\z/)
    abort('::error::Expected an iOS Simulator destination with an explicit OS version and device name.')
  end
  version = ->(value) { value.split('.').map(&:to_i).values_at(0, 1, 2).map { |part| part || 0 } }
  runtimes = JSON.parse(simctl('list', 'runtimes', '--json')).fetch('runtimes')
  runtime = runtimes.find do |item|
    item['isAvailable'] && item['identifier'].start_with?('com.apple.CoreSimulator.SimRuntime.iOS-') && version.call(item['version']) == version.call(fields['OS'])
  end
  abort("::error::No available iOS #{fields['OS']} runtime.") unless runtime
  device_type = runtime.fetch('supportedDeviceTypes').find { |item| item['name'] == fields['name'] }
  abort("::error::#{fields['name']} is not supported by iOS #{fields['OS']}.") unless device_type

  # Persist ownership before creation so cleanup also handles partial failures.
  state = { 'name' => "OpenSwiftUI-#{SecureRandom.uuid}", 'runtime' => runtime.fetch('identifier') }
  File.write(state_path, JSON.generate(state), mode: 'wx')
  udid = simctl('create', state.fetch('name'), device_type.fetch('identifier'), state.fetch('runtime')).strip
  abort('::error::simctl returned an invalid device UDID.') unless udid.match?(/\A[0-9A-Fa-f-]{36}\z/)
  warn "Created test simulator #{state.fetch('name')} (#{udid})."
  # Leave the source shut down so Spotlight cannot create protected data before cloning.
  unless simslim.to_s.empty?
    unless system(simslim, 'on', udid, '--no-boot', '--keep', keep.join(','), out: $stderr)
      warn "::warning::SimSlim failed for #{udid}. Continuing without the source profile."
    end
  end
  puts "platform=iOS Simulator,id=#{udid}"
when 'run'
  arguments = ARGV.drop(3)
  abort('Usage: test_simulator.rb run STATE_PATH -- COMMAND [ARGUMENTS]') unless destination == '--' && !arguments.empty?
  # A clone has its own launchd overrides. Only parallel workers need a live pass.
  exec(*arguments) if simslim.to_s.empty? || arguments.each_cons(2).include?(%w[-parallel-testing-enabled NO])

  # 'on --no-reboot' waits for bootstatus, which can time out on a cold worker.
  # 'disable' only acts on a running device and never boots a discarded clone.
  services = worker_services(simslim, keep)
  if services.empty?
    warn '::warning::Could not read the SimSlim profile. Continuing without worker overrides.'
    exec(*arguments)
  end

  attempted = {}
  operations = {}
  last_failures = []
  interrupted = nil
  %w[INT TERM].each { |signal| Signal.trap(signal) { interrupted ||= signal } }
  test = Process.detach(Process.spawn(*arguments, pgroup: true))
  begin
    until interrupted || test.join(1)
      failures = []
      clones = owned_simulators(state_path, failures, clones_only: true) { interrupted || !test.alive? }
      break if interrupted || !test.alive?

      booted = clones.map do |_, device|
        device.fetch('udid') if device.fetch('state') == 'Booted'
      end.compact
      operations.delete_if do |udid, child|
        # Xcode can delete a clone while Tuist is still processing the result.
        next false unless child.join(0) || (failures.empty? && !booted.include?(udid))

        finish_simslim(udid, child)
        true
      end
      booted.each do |udid|
        break if interrupted || test.join(0)
        next if attempted[udid]

        attempted[udid] = true
        pid = Process.spawn(simslim, 'disable', udid, services.join(','), pgroup: true, out: $stderr)
        operations[udid] = Process.detach(pid)
      rescue SystemCallError => error
        warn "::warning::SimSlim failed for #{udid}: #{error.message}"
      end
      (failures - last_failures).each { |failure| warn "::warning::#{failure}" }
      last_failures = failures
    end
  ensure
    stop_process_group(test)
    operations.each { |udid, child| finish_simslim(udid, child) }
  end
  exit(128 + Signal.list.fetch(interrupted)) if interrupted
  status = test.value
  exit(status.exitstatus || 128 + status.termsig)
when 'cleanup'
  exit unless File.exist?(state_path)
  failures = []
  owned_simulators(state_path, failures).each do |device_set, device|
    udid = device.fetch('udid')
    Open3.capture3('xcrun', 'simctl', *device_set, 'shutdown', udid) unless device['state'] == 'Shutdown'
    _, error, status = Open3.capture3('xcrun', 'simctl', *device_set, 'delete', udid)
    if status.success?
      warn "Removed test simulator #{device.fetch('name')} (#{udid})."
      next
    end
    # Xcode can remove a worker between the initial lookup and deletion.
    if !device_set.empty? && error.lines.any? { |line| line.chomp == "Invalid device: #{udid}" }
      remaining = owned_simulators(state_path, failures, clones_only: true)
      next if remaining.none? { |_, clone| clone.fetch('udid') == udid }
    end
    failures << "#{udid}: #{error}"
  end
  abort("::error::Simulator cleanup failed: #{failures.join('; ')}") unless failures.empty?
  File.delete(state_path)
else
  abort('Usage: test_simulator.rb create|run|cleanup STATE_PATH ...')
end
