//
//  CAUpdateMask.h
//  OpenSwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef CAUpdateMask_h
#define CAUpdateMask_h

#include "OpenSwiftUIBase.h"

/// Bitmask values for `CALayer.disableUpdateMask` controlling which Core Animation
/// render and update passes may include the layer.
typedef OPENSWIFTUI_OPTIONS(uint32_t, CAUpdateMask) {
    CAUpdateMaskDisplay = 1 << 0,
    CAUpdateMaskSnapshot = 1 << 1,
    CAUpdateMaskUnprotected = 1 << 2,
    CAUpdateMaskProtected = 1 << 3,
    CAUpdateMaskInhibitCloning = 1 << 4,
    CAUpdateMaskOcclusionDetection = 1 << 5,
    CAUpdateMaskSecure = 1 << 6,
    CAUpdateMaskDisplayStream = 1 << 7,
    CAUpdateMaskNeverClone = 1 << 8,
    CAUpdateMaskContextualAssistance = 1 << 9,
    CAUpdateMaskAllowedRemoteControl = 1 << 10,
};

#endif /* CAUpdateMask_h */
