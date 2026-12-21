# Localization

User-facing strings live in `Resources/<lang>.lproj/Localizable.strings` and
pluralized formats in `Localizable.stringsdict`.

## Layout

`Resources/en.lproj` is the development-language catalog and the fallback for
missing keys.

Translations are included for: ar, ca, cs, da, de, el, en-GB, es, fr, he, hi,
hr, hu, id, it, ja, ko, ms, nb, nl, pl, pt, ro, ru, sk, sv, th, tr, uk, vi,
zh-Hans, zh-Hant.

To add a language, copy `en.lproj` to `Resources/<lang>.lproj/` and translate its
files.

The bundle is installed by Theos at:

```
<prefix>/Library/Application Support/iMessageWrapped/iMessageWrapped.bundle
```

`IMWLocalization` resolves it with `ROOT_PATH_NS` from `<rootless.h>`.

## API

```objc
#import "Localization/IMWLocalization.h"

// Static string.
IMWLocalizedString(@"welcome.startButton.title", @"Title of the Start button")

// Format string (locale-aware formatting and plural rules).
IMWLocalizedFormat(@"common.messages", (unsigned long)count)

// Year without grouping separators, localized digits.
IMWYearString(year)
```

- Keys are semantic and namespaced: `<feature>.<element>[.<variant>]`.
- Use separate keys for code-selected variants (current vs. completed year,
  singular/plural handled by `stringsdict`), never sentence fragments.
- Always use positional format arguments (`%1$@`, `%2$@`) so translations can
  reorder words.
- Pluralized strings go in `Localizable.stringsdict` with
  `NSStringLocalizedFormatKey` and variables using
  `NSStringPluralRuleType` / `NSStringFormatValueTypeKey`.
- Use `[NSString localizedStringWithFormat:]`-style formatting through
  `IMWLocalizedFormat`, not `+[NSString stringWithFormat:]`.

## Brand

`iMessage Wrapped` is a product name and is not translated. It is hardcoded
where shown directly, and passed as an argument (`%1$@`) when it appears inside
a localized sentence (for example the summary heading) so translations can
still reorder the surrounding words.

## Right-to-left layouts

- UIKit's layout direction mirrors leading/trailing constraints and natural
  text alignment automatically; custom direction-aware logic uses
  `effectiveUserInterfaceLayoutDirection` or
  `userInterfaceLayoutDirectionForSemanticContentAttribute:`.
- Use `leadingAnchor`/`trailingAnchor`, `NSDirectionalEdgeInsets`, and
  `NSTextAlignmentNatural`; avoid `leftAnchor`, `rightAnchor`, and fixed
  left/right alignments.
- Custom-drawn or gesture-driven UI must handle direction explicitly. The
  story pager lays out pages right-to-left, mirrors swipe navigation and
  swipe-off dismissal, and flips parallax; the progress indicator and bar
  chart fill/order right-to-left.
