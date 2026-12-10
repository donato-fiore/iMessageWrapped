#import "IMWAttributedBodyDecoder.h"

static const uint8_t IMWStringMarker[] = {'N', 'S', 'S', 't', 'r', 'i', 'n', 'g'};
static const NSUInteger IMWStringMarkerLength = sizeof(IMWStringMarker);

// Typedstream integers are stored as a literal byte below 0x80, or as a tag
// followed by a little-endian value of 2, 4, or 8 bytes.
static BOOL IMWReadTypedstreamInteger(const uint8_t *bytes, NSUInteger length,
                                      NSUInteger *offset, NSUInteger *value) {
    if (*offset >= length) return NO;

    uint8_t tag = bytes[*offset];
    if (tag <= 0x7f) {
        *value = tag;
        *offset += 1;
        return YES;
    }

    NSUInteger byteCount;
    switch (tag) {
        case 0x81: byteCount = 2; break;
        case 0x82: byteCount = 4; break;
        case 0x83: byteCount = 8; break;
        default: return NO;
    }
    if (length - *offset - 1 < byteCount) return NO;

    uint64_t parsed = 0;
    for (NSUInteger index = 0; index < byteCount; index++) {
        parsed |= (uint64_t)bytes[*offset + 1 + index] << (8 * index);
    }
    *value = (NSUInteger)parsed;
    *offset += byteCount + 1;
    return YES;
}

@implementation IMWAttributedBodyDecoder

+ (NSString *)textFromAttributedBody:(NSData *)data {
    if (data.length < IMWStringMarkerLength) return nil;

    const uint8_t *bytes = data.bytes;
    NSUInteger length = data.length;
    NSData *marker = [NSData dataWithBytes:IMWStringMarker length:IMWStringMarkerLength];
    NSUInteger searchLocation = 0;

    while (searchLocation + IMWStringMarkerLength <= length) {
        NSRange searchRange = NSMakeRange(searchLocation, length - searchLocation);
        NSRange markerRange = [data rangeOfData:marker options:0 range:searchRange];
        if (markerRange.location == NSNotFound) break;

        // The primary string follows the archive's NSString class declaration:
        // class version, object tag, 0x84, 0x01, then the '+' string type.
        NSUInteger offset = NSMaxRange(markerRange);
        if (offset <= length && length - offset >= 5 &&
            bytes[offset] == 0x01 &&
            (bytes[offset + 1] == 0x94 || bytes[offset + 1] == 0x95 || bytes[offset + 1] == 0x96) &&
            bytes[offset + 2] == 0x84 &&
            bytes[offset + 3] == 0x01 &&
            bytes[offset + 4] == 0x2b) {
            NSUInteger cursor = offset + 5;
            NSUInteger stringLength = 0;
            if (IMWReadTypedstreamInteger(bytes, length, &cursor, &stringLength) &&
                stringLength <= length - cursor) {
                NSString *text = [[NSString alloc] initWithBytes:bytes + cursor length:stringLength encoding:NSUTF8StringEncoding];
                if (text) return text;
            }
        }

        searchLocation = markerRange.location + 1;
    }

    return nil;
}

@end
