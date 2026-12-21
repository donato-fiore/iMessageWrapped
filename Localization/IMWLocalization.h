#import <Foundation/Foundation.h>

// Looks up a key in the tweak's Localizable strings, falling back to the
// development-language catalog (en.lproj) and finally to the key itself.
FOUNDATION_EXPORT NSString *IMWLocalizedString(NSString *key, NSString *comment);

// Looks up a key and formats it with the current locale. Use this instead of
// +[NSString stringWithFormat:] so decimal separators and plural rules apply.
FOUNDATION_EXPORT NSString *IMWLocalizedFormat(NSString *key, ...);

// Formats a calendar year for display without grouping separators.
FOUNDATION_EXPORT NSString *IMWYearString(NSInteger year);
