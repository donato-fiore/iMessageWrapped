#import "IMWLocalization.h"
#import <rootless.h>
#import <stdarg.h>

static NSBundle *IMWBundle(void) {
    static NSBundle *bundle;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSString *path = ROOT_PATH_NS(@"/Library/Application Support/iMessageWrapped/iMessageWrapped.bundle");
        bundle = [NSBundle bundleWithPath:path];
    });
    return bundle;
}

static NSBundle *IMWFallbackBundle(void) {
    static NSBundle *bundle;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSString *path = [IMWBundle() pathForResource:@"en" ofType:@"lproj"];
        if (path) bundle = [NSBundle bundleWithPath:path];
    });
    return bundle;
}

static NSString *IMWLookup(NSBundle *bundle, NSString *key) {
    if (!bundle) return nil;
    NSString *value = [bundle localizedStringForKey:key value:key table:@"Localizable"];
    return [value isEqualToString:key] ? nil : value;
}

NSString *IMWLocalizedString(NSString *key, NSString *comment) {
    (void)comment;
    if (key.length == 0) return @"";

    NSString *value = IMWLookup(IMWBundle(), key);
    if (value) return value;

    value = IMWLookup(IMWFallbackBundle(), key);
    return value ?: key;
}

NSString *IMWLocalizedFormat(NSString *key, ...) {
    NSString *format = IMWLocalizedString(key, nil);

    va_list arguments;
    va_start(arguments, key);
    NSString *result = [[NSString alloc] initWithFormat:format locale:[NSLocale currentLocale] arguments:arguments];
    va_end(arguments);
    return result;
}

NSString *IMWYearString(NSInteger year) {
    NSNumberFormatter *formatter = [NSNumberFormatter new];
    formatter.locale = [NSLocale currentLocale];
    formatter.numberStyle = NSNumberFormatterNoStyle;
    formatter.usesGroupingSeparator = NO;
    return [formatter stringFromNumber:@(year)];
}

