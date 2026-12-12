#import "IMWContactStats.h"
#import <Contacts/Contacts.h>

@implementation IMWContactStats

- (instancetype)initWithIdentifier:(NSString *)identifier
                             stats:(IMWMessageStats)stats {
    self = [super init];

    if (self) {
        _contactIdentifier = [identifier copy];
        _messageStats = stats;
        CNContact *contact = [self _contactForIdentifier:identifier];
        NSString *name = contact ? [CNContactFormatter stringFromContact:contact
                                                                   style:CNContactFormatterStyleFullName] : nil;
        _displayName = [(name.length ? name : identifier) copy];
        if (contact.thumbnailImageData.length) {
            _contactImage = [UIImage imageWithData:contact.thumbnailImageData];
        }
    }

    return self;
}

- (NSString *)description {
    return [NSString stringWithFormat:@"<IMWContactStats: %p; identifier = %@; displayName = %@; sent = %lu; received = %lu; total = %lu>",
            self, self.contactIdentifier, self.displayName, (unsigned long)self.messageStats.sent,
            (unsigned long)self.messageStats.received, (unsigned long)self.messageStats.total];
}

- (CNContact *)_contactForIdentifier:(NSString *)identifier {
    if (!identifier) return nil;

    CNContactStore *store = [[CNContactStore alloc] init];
    NSPredicate *predicate;
    if ([identifier containsString:@"@"]) {
        predicate = [CNContact predicateForContactsMatchingEmailAddress:identifier];
    } else {
        CNPhoneNumber *number = [CNPhoneNumber phoneNumberWithStringValue:identifier];
        predicate = [CNContact predicateForContactsMatchingPhoneNumber:number];
    }

    NSArray *keys = @[[CNContactFormatter descriptorForRequiredKeysForStyle:CNContactFormatterStyleFullName],
                      CNContactThumbnailImageDataKey];
    NSArray<CNContact *> *matches = [store unifiedContactsMatchingPredicate:predicate keysToFetch:keys error:NULL];
    return matches.count == 1 ? matches.firstObject : nil;
}

@end
