# Messages database wrapper

`IMWMessageDatabase` is a synchronous, serialized, read-only SQLite wrapper for
`/var/mobile/Library/SMS/sms.db`. Call it on a background queue in a process with
access to that file. Opening it does not grant database access.

The Makefile builds it into the tweak and links sqlite3. There is no singleton or
public close method: retain an instance while using it; it closes on deallocation.
A failed query returns nil/NO with NSError, rather than an apparent zero count.
Each method uses a separate consistent read transaction. Multiple method calls
can observe different snapshots if Messages changes between them.

```objc
#import "Database/IMWMessageDatabase.h"

dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    NSError *error = nil;
    IMWMessageDatabase *database = [[IMWMessageDatabase alloc]
        initWithPath:IMWMessageDatabase.defaultDatabasePath
        bodyDecoder:nil
        error:&error];
    if (!database) {
        NSLog(@"Database unavailable: %@", error);
        return;
    }

    NSCalendar *calendar = [[NSCalendar alloc]
        initWithCalendarIdentifier:NSCalendarIdentifierISO8601];
    calendar.timeZone = [NSTimeZone localTimeZone];
    NSDateComponents *components = [NSDateComponents new];
    components.year = 2026;
    components.month = 1;
    components.day = 1;
    NSDate *start = [calendar dateFromComponents:components];
    NSDate *end = [calendar dateByAddingUnit:NSCalendarUnitYear
                                      value:1 toDate:start options:0];

    IMWMessageCounts *counts = [database countsFromDate:start toDate:end error:&error];
    if (!counts) { NSLog(@"Count failed: %@", error); return; }
    NSLog(@"Sent: %lld; received: %lld", (long long)counts.sent, (long long)counts.received);

    NSArray<IMWMessageBucket *> *days = [database bucketsFromDate:start toDate:end
        unit:IMWMessageBucketDay calendar:calendar error:&error];
    if (!days) { NSLog(@"Buckets failed: %@", error); return; }

    NSArray<IMWHandleStatistics *> *handles = [database handleStatisticsFromDate:start
        toDate:end includeGroupRecipients:NO error:&error];
    if (!handles) { NSLog(@"Handles failed: %@", error); return; }
    // Publish results to your UI on the main queue.
});
```

## Population and attribution

The common filter includes ordinary association-type-zero messages, including
attachment-only messages. It excludes system/service events, retracted rows,
Recently Deleted when its join table exists, and outgoing rows without is_sent=1
or with a nonzero error. It does not require delivery/read receipts. It includes
all services; it does not equate the filename sms.db with SMS-only traffic.

This is an explicit reporting policy, not an exhaustive classification of every
Apple message type. It can exclude standalone stickers or app content represented
with other association types. Pending/scheduled outgoing entries must satisfy the
sent-state filter to enter the population. Verify those flags on your target
builds before shipping. Date storage is assumed to be Apple-epoch nanoseconds;
legacy imported timestamps in other units need a separate migration adapter.

Handle statistics default to chats with exactly one distinct participant handle.
Incoming credits its sender; outgoing credits the remote chat handle, including
rows with message.handle_id=0. With group attribution enabled, each outgoing
message credits each distinct current recipient handle once. Incoming group rows
credit only their sender. Duplicate join rows do not multiply counts.

Handles are not people. Phone/email aliases and different services can identify
the same person; resolve them through Contacts before labeling results “favorite
contacts” or “unique contacts.” Aggregated handle counts cannot safely merge group
aliases without message-level deduplication. Historical membership is not known
from chat_handle_join; group results explicitly use current membership.

Calendar buckets are zero-filled and use the supplied calendar/timezone, including
DST and week-year rules. A partial bucket starts at its actual calendar boundary,
possibly before the requested start. Counts still honor the exact half-open range.
Ranges exceeding 100000 buckets fail to prevent unbounded allocation.

## Bodies, words and emoji

`enumerateMessagesFromDate:toDate:usingBlock:error:` streams selected rows in date
and row-ID order. It retains raw attributedBody and optional message_summary_info.
The decoder hook takes archived data and returns decoded plain text. A successful
result, including an empty string, takes precedence over the text column. A nil
result retains plain text as a fallback and sets bodyNeedsDecoding; decoder errors
are exposed on the message. With no decoder, any archived body is explicitly
marked unresolved. Query success does not mean every body was decoded.

No guessed typedstream parser or generic NSKeyedUnarchiver fallback is included.
Supply a verified format-aware decoder before calculating complete emoji/word
statistics. Handle partial retractions and edit metadata at that layer before
labeling text as the latest visible body; raw summary data is exposed for that
purpose. A body-only decoder hook does not resolve part-level edit metadata.
Count Unicode emoji sequences as grapheme clusters with emoji sequence validation,
and tokenize words with NLTokenizer. Reaction emoji are deliberately excluded
from this ordinary-message enumeration. The wrapper does not yet implement those
text analyses or Contacts authorization/resolution.

Callbacks run on the private serial queue, inside a read transaction; keep them
short. Do not reenter the wrapper or synchronously dispatch to a queue waiting on
this read. Reentrant calls on the same instance fail explicitly. For expensive
text analysis, collect a bounded batch or use a SQLite backup snapshot rather than
holding a live WAL read transaction for a long period.

## Verification

Run `Tests/run.sh` on macOS. It compiles and exercises the actual Objective-C
wrapper against a synthetic SQLite WAL database: filtering, outgoing handle zero,
group deduplication, calendar DST/empty buckets, body decoding coverage/precedence,
reentrant reads, early stop, consistent snapshots, repeated reads, missing optional
schema, schema rejection, missing paths and SQL failures. Test fixtures contain no
personal messages. Native device behavior and archive decoding still require
on-device validation.

Build the tweak with `make THEOS=/Users/fiore/theos`. No installation is required
for the fixture tests.
