//
//  NSTextAttachment.m
//  OpenSwiftUI_SPI

#include "NSTextAttachment.h"

#if OPENSWIFTUI_TARGET_OS_DARWIN

#import <Foundation/Foundation.h>

OPENSWIFTUI_ASSUME_NONNULL_BEGIN

NSObject * _Nullable _OpenSwiftUINSTextAttachmentGetImage(NSTextAttachment *attachment) {
    return (NSObject *)(id)attachment.image;
}

void _OpenSwiftUINSTextAttachmentSetImage(NSTextAttachment *attachment, NSObject * _Nullable image) {
    attachment.image = (id)image;
}

NSData * _Nullable _OpenSwiftUINSTextAttachmentGetContents(NSTextAttachment *attachment) {
    return attachment.contents;
}

#if OPENSWIFTUI_TARGET_OS_OSX
id _Nullable _OpenSwiftUINSTextAttachmentGetAttachmentCell(NSTextAttachment *attachment) {
    return attachment.attachmentCell;
}

void _OpenSwiftUINSTextAttachmentSetAttachmentCell(NSTextAttachment *attachment, id _Nullable attachmentCell) {
    attachment.attachmentCell = attachmentCell;
}
#endif

OPENSWIFTUI_ASSUME_NONNULL_END

#endif
