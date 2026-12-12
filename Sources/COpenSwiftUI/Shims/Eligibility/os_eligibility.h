//
//  os_eligibility.h
//  COpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP

#ifndef os_eligibility_h
#define os_eligibility_h

#include "OpenSwiftUIBase.h"

#if OPENSWIFTUI_TARGET_OS_DARWIN

#include <stdint.h>
#include <xpc/xpc.h>

OPENSWIFTUI_ASSUME_NONNULL_BEGIN

OPENSWIFTUI_EXTERN_C_BEGIN

typedef OPENSWIFTUI_ENUM(uint64_t, EligibilityDomainType) {
    EligibilityDomainTypeInvalid = 0,
    EligibilityDomainTypeGreymatter = 122,
};

typedef OPENSWIFTUI_ENUM(uint64_t, EligibilityAnswer) {
    EligibilityAnswerInvalid = 0,
    EligibilityAnswerNotYetAvailable = 1,
    EligibilityAnswerNotEligible = 2,
    EligibilityAnswerMaybe = 3,
    EligibilityAnswerEligible = 4,
};

typedef OPENSWIFTUI_ENUM(uint64_t, EligibilityAnswerSource) {
    EligibilityAnswerSourceInvalid = 0,
    EligibilityAnswerSourceComputed = 1,
    EligibilityAnswerSourceForced = 2,
};

OPENSWIFTUI_EXPORT
int os_eligibility_get_domain_answer(
    EligibilityDomainType domain,
    EligibilityAnswer * _Nullable answer_ptr,
    EligibilityAnswerSource * _Nullable answer_source_ptr,
    xpc_object_t _Nullable * _Nullable status_ptr,
    xpc_object_t _Nullable * _Nullable context_ptr
);

OPENSWIFTUI_EXTERN_C_END

OPENSWIFTUI_ASSUME_NONNULL_END

#endif /* OPENSWIFTUI_TARGET_OS_DARWIN */

#endif /* os_eligibility_h */
