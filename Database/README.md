# Database layer

`IMWMessageDatabase` is a synchronous, read-only SQLite wrapper around the
Messages database at `/var/mobile/Library/SMS/sms.db`.
`IMWDatabaseSnapshot` runs the queries the UI needs for one calendar year and
packages the results. `model/IMWContactStats` resolves a chat identifier to a
Contacts name and thumbnail.

The wrapper must run in a process that can read `sms.db` (a jailbroken device,
or a simulator with that file available). Opening the database does not grant
file access; a sandboxed app cannot use this layer.

## Usage

### Yearly snapshot

```objc
#import "Database/IMWDatabaseSnapshot.h"

NSError *error = nil;
NSInteger year = [IMWDatabaseSnapshot currentYear];
IMWDatabaseSnapshot *snapshot = [IMWDatabaseSnapshot snapshotForYear:year error:&error];
if (!snapshot) {
    NSLog(@"Snapshot failed: %@", error);
    return;
}

// snapshot.year, .messageStats, .monthlyMessageStats, .topContacts,
// .topEmoji, .totalEmojiSent, .longestContactStreak
// snapshot.isInProgress is YES while `year` is the calendar year in progress.
```

`+currentYear` returns the calendar year containing today. The tweak always
builds the snapshot for that year, so statistics cover January 1 through now and
the UI says "A look back at your year so far." `snapshotForYear:` also
accepts a completed year. A year with no messages still produces a snapshot
(zero counts, empty arrays, nil streak); it returns nil only when a query fails.

### Individual queries

```objc
#import "Database/IMWMessageDatabase.h"

NSError *error = nil;
IMWMessageDatabase *database = [[IMWMessageDatabase alloc] initWithError:&error];
if (!database) { /* handle error */ }

IMWMessageStats stats = [database getMessageStatsForYear:year error:&error];

NSArray<NSValue *> *months = [database getMonthlyMessageStatsForYear:year error:&error];
for (NSValue *value in months) {
    IMWMessageStats month;
    [value getValue:&month size:sizeof(month)];
    // January is index 0; December is index 11.
}

NSArray<IMWContactStats *> *contacts =
    [database getTopContactsForYear:year limit:5 error:&error];
NSUInteger emojiTotal = 0;
NSArray<IMWEmojiCount *> *emoji =
    [database getTopEmojiCountsForYear:year limit:5 total:&emojiTotal error:&error];
IMWContactStreak *streak =
    [database getLongestContactStreakForYear:year error:&error];
```

All calls are synchronous and serialized per instance. They issue separate
statements without one wrapping transaction, so consecutive calls can observe
different snapshots if Messages writes in between. Run them off the main queue
and retain the database while using it; it closes on deallocation.

## Year ranges

Year-scoped queries use the half-open interval

`[January 1 00:00 of year, January 1 00:00 of year + 1)`

in the device's local time zone with the Gregorian calendar. Querying the current
year therefore yields year-to-date statistics. Years outside 2001–9999 are
rejected.

`getMonthlyMessageStatsForYear:error:` always returns 12 boxed
`IMWMessageStats` values (January at index 0). Months that have not happened yet
are zero-filled; the monthly activity view trims them when
`IMWDatabaseSnapshot.isInProgress` is YES.

## Message population

Every query starts from this row set (`_messageSource`):

- `message.date > 0`
- `message.is_from_me IN (0, 1)`
- when the column exists, `COALESCE(associated_message_type, 0) = 0`
  (excludes tapbacks/reactions and other associated messages)
- when the column exists, `COALESCE(item_type, 0) = 0`
  (excludes rows with a nonzero item type)
- the message does not belong to a chat whose `chat_identifier` starts with
  `urn:biz:` (excludes business-account chats from all analysis)

Timestamps are stored as Apple-epoch nanoseconds on current iOS, while the
queries bind seconds since 2001-01-01. Values of at least 1,000,000,000,000 are
divided by `1e9`; smaller values are treated as seconds already.

The wrapper does not check `is_sent` or delivery/error flags, and it does not
consult the Recently Deleted join table. All services (iMessage, SMS, RCS) are
included. Add filters here before exposing different reporting semantics.

## Contacts, top contacts and streaks

Contact statistics are attributed through the chat rather than
`message.handle_id`:

- `message` → `chat_message_join` → `chat`
- `DISTINCT message_id, seconds, is_from_me` is kept so duplicate joins do not
  multiply counts
- only one-to-one chats (`chat.style = 45`) participate
- the contact identifier is `chat.chat_identifier`

`getTopContactsForYear:limit:error:` groups by identifier, counts outgoing rows
as sent and incoming rows as received, drops empty identifiers, and orders by
total descending then identifier ascending.

`getLongestContactStreakForYear:error:` finds the longest run of consecutive
calendar days with at least one message per contact inside the year. If the
winning run ends on December 31, it is extended into the following year for as
long as the contact keeps messaging daily. That extension only applies to a
completed year; the in-progress year never reaches December 31. The result is
nil when no chat activity exists or a query fails.

`getLongestDailyStreakForContact:error:` returns the longest daily run for one
identifier across all history, not restricted to a year.

Contact names and images come from `IMWContactStats`, which looks up exactly one
Contacts match by phone number or email address. Without Contacts access the
lookup yields no match, so the raw identifier is displayed.

## Emoji

`getTopEmojiCountsForYear:...` scans outgoing message text and enumerates
grapheme clusters. Cluster detection uses the private `_containsEmoji` selector
from the EmojiFoundation private framework, which the Makefile links.

- The `total` out-parameter counts every detected outgoing emoji.
- The favorites list ranks remaining emoji by count, then lexicographically.
- Square/colored-square emoji used by Wordle-style games are excluded from the
  ranking when `g_filterLikelyWordleEmojis` is YES (default). They still count
  toward the total.
- `limit` caps the returned favorites. A limit of 0 returns no favorites; when
  `total` is requested it still computes the total.

The query reads `message.text` and falls back to decoding `message.attributedBody`
when the text column is empty. The decoder extracts the primary string from the
typedstream archive (`Database/IMWAttributedBodyDecoder`), which recovers text
and emoji on current iOS versions where `text` is often NULL. Attachment and
sticker content is still not analyzed; decoded attachment placeholders do not
contain emoji.

## Model types

- `IMWMessageStats` (`model/Structs.h`): `sent`, `received`, `total`.
- `IMWContactStats`: identifier, display name, thumbnail, and per-contact
  `IMWMessageStats`.
- `IMWEmojiCount`: emoji string and count.
- `IMWContactStreak`: contact name, image, day count, and start/end dates.
- `IMWDatabaseSnapshot`: aggregate values for one year plus `isInProgress`.

## Verification

There is no automated test suite in this repository. Build the tweak with
`make THEOS=/path/to/theos`; the database layer is exercised through the
on-device Messages database. Test SQL changes against a copy of `sms.db` first,
because optional columns vary by iOS version.
