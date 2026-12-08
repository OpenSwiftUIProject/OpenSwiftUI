//
//  CADisableUpdateMask.h
//  OpenSwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef CADisableUpdateMask_h
#define CADisableUpdateMask_h

#include "OpenSwiftUIBase.h"

/// Bitmask values for `CALayer.disableUpdateMask` controlling which Core Animation
/// render and update passes may include the layer.
typedef OPENSWIFTUI_OPTIONS(uint32_t, CADisableUpdateMask) {
    CADisableUpdateMaskDisplay = 1 << 0,
    CADisableUpdateMaskSnapshot = 1 << 1,
    CADisableUpdateMaskUnprotected = 1 << 2,
    CADisableUpdateMaskProtected = 1 << 3,
    CADisableUpdateMaskInhibitCloning = 1 << 4,
    CADisableUpdateMaskOcclusionDetection = 1 << 5,
    CADisableUpdateMaskSecure = 1 << 6,
    CADisableUpdateMaskDisplayStream = 1 << 7,
    CADisableUpdateMaskNeverClone = 1 << 8,
    CADisableUpdateMaskContextualAssistance = 1 << 9,
    CADisableUpdateMaskAllowedRemoteControl = 1 << 10,
};

#endif /* CADisableUpdateMask_h */
