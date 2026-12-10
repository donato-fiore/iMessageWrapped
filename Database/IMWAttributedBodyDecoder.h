#import <Foundation/Foundation.h>

@interface IMWAttributedBodyDecoder : NSObject

// Decodes the plain text from a Messages `attributedBody` typedstream blob.
// Returns nil when the blob cannot be parsed or contains no readable UTF-8 string.
+ (NSString *)textFromAttributedBody:(NSData *)data;

@end
