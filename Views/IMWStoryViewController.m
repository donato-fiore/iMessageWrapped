#import "IMWStoryViewController.h"
#import "Core/IMWBackdropView.h"
#import "Core/IMWPageProgressView.h"
#import "Core/IMWPageView.h"
#import "Core/IMWMessageEffect.h"
#import "Core/IMWPullDownDismissController.h"
#import "IMWMessageTotalsView.h"
#import "IMWTopContactsView.h"
#import "IMWTopEmojiView.h"
#import "IMWMonthlyActivityView.h"
#import "IMWContactStreakView.h"
#import "IMWYearComparisonView.h"
#import "IMWSummaryView.h"
#import "../Database/IMWDatabaseSnapshot.h"
#import "../Localization/IMWLocalization.h"

static CGFloat const kIMWPageInset = 20;
static CGFloat const kIMWHeaderTop = 8;
static CGFloat const kIMWHeaderBottomGap = 16;
static CGFloat const kIMWPageBottomInset = 16;
static CGFloat const kIMWCloseButtonSize = 44;
static CGFloat const kIMWPageScaleDrop = 0.07;
static CGFloat const kIMWPageAlphaDrop = 0.45;
static CGFloat const kIMWPageLift = 10;
static CGFloat const kIMWContentParallax = 26;
static CGFloat const kIMWPageAnimationThreshold = 0.85;
static CGFloat const kIMWSwipeOffVelocityProjection = 0.2;

static CGFloat IMWClamp(CGFloat value, CGFloat lower, CGFloat upper) {
    return MAX(lower, MIN(upper, value));
}

static CGFloat IMWSwipeOffThreshold(CGFloat pageWidth) {
    return MAX(120.0, MIN(220.0, pageWidth * 0.3));
}

static UIColor *IMWBlendColors(UIColor *from, UIColor *to, CGFloat progress, UITraitCollection *traits) {
    UIColor *a = [from resolvedColorWithTraitCollection:traits];
    UIColor *b = [to resolvedColorWithTraitCollection:traits];

    CGFloat redA = 0, greenA = 0, blueA = 0, alphaA = 0;
    CGFloat redB = 0, greenB = 0, blueB = 0, alphaB = 0;
    if (![a getRed:&redA green:&greenA blue:&blueA alpha:&alphaA] || ![b getRed:&redB green:&greenB blue:&blueB alpha:&alphaB]) {
        return progress < 0.5 ? from : to;
    }

    return [UIColor colorWithRed:redA + (redB - redA) * progress green:greenA + (greenB - greenA) * progress blue:blueA + (blueB - blueA) * progress alpha:alphaA + (alphaB - alphaA) * progress];
}

@interface IMWStoryViewController () <UIScrollViewDelegate, UIGestureRecognizerDelegate, IMWPullDownDismissControllerDelegate, IMWPullDownDismissControllerDragDelegate>
- (BOOL)_canBeginDismissDragWithGesture:(UIPanGestureRecognizer *)gesture;
- (void)_beginDismissDragWithGesture:(UIPanGestureRecognizer *)gesture;
- (void)_dismissWithAnimation:(BOOL)animated;
- (void)_restoreScrollViewsAfterDismissDrag;
- (UIScrollView *)_innerScrollViewForGesture:(UIGestureRecognizer *)gesture;
- (void)_handleSwipeOffPan:(UIPanGestureRecognizer *)gesture;
- (void)_beginSwipeOffWithGesture:(UIPanGestureRecognizer *)gesture;
- (void)_endSwipeOffWithVelocity:(CGFloat)velocityX;
- (void)_commitSwipeOffWithVelocity:(CGFloat)velocityX;
- (void)_cancelSwipeOff;
- (void)_restoreScrollViewsAfterSwipeOff;
@end

@implementation IMWStoryViewController {
    UIView *_sheetContainer;
    IMWBackdropView *_backdrop;
    UIView *_contentContainer;
    UIScrollView *_scrollView;
    IMWPageProgressView *_progressView;
    UIButton *_closeButton;
    IMWPullDownDismissController *_dismissController;
    UIPanGestureRecognizer *_swipeOffGesture;
    UIScrollView *_swipeOffInnerScrollView;
    CGFloat _swipeOffOverdrag;
    BOOL _swipeOffDragging;
    BOOL _swipeOffSettling;
    BOOL _swipeOffHapticTriggered;
    UIScrollView *_activeInnerScrollView;
    UISelectionFeedbackGenerator *_feedbackGenerator;
    NSArray<IMWPageView *> *_pages;
    NSArray<UIColor *> *_accents;
    NSMutableIndexSet *_animatedPages;
    NSInteger _currentPage;
    CGFloat _pageWidth;
    BOOL _layoutIsRTL;
    BOOL _hasAppeared;
    IMWMessageEffect *_confetti;
    BOOL _hasPlayedFinale;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    _layoutIsRTL = [UIView userInterfaceLayoutDirectionForSemanticContentAttribute:self.view.semanticContentAttribute] == UIUserInterfaceLayoutDirectionRightToLeft;
    // Transparent root: moving the sheet away reveals the conversation list.
    self.view.backgroundColor = [UIColor clearColor];

    // One sheet holds the backdrop and all content, so everything moves as a
    // single unit during the pull-down gesture.
    _sheetContainer = [[UIView alloc] initWithFrame:self.view.bounds];
    _sheetContainer.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:_sheetContainer];

    _backdrop = [[IMWBackdropView alloc] initWithFrame:_sheetContainer.bounds];
    _backdrop.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [_sheetContainer addSubview:_backdrop];

    _contentContainer = [[UIView alloc] initWithFrame:_sheetContainer.bounds];
    _contentContainer.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [_sheetContainer addSubview:_contentContainer];

    _pages = [self _buildPages];
    _accents = [self _accentColorsForPages:_pages];
    _animatedPages = [NSMutableIndexSet indexSet];
    for (IMWPageView *page in _pages) {
        [page prepareForDisplay];
    }

    _scrollView = [UIScrollView new];
    _scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    _scrollView.pagingEnabled = YES;
    _scrollView.showsHorizontalScrollIndicator = NO;
    _scrollView.showsVerticalScrollIndicator = NO;
    _scrollView.alwaysBounceHorizontal = YES;
    _scrollView.directionalLockEnabled = YES;
    _scrollView.decelerationRate = UIScrollViewDecelerationRateFast;
    _scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    _scrollView.accessibilityHint = IMWLocalizedString(@"story.scrollView.accessibilityHint", @"Accessibility hint for swiping between pages");
    // The pager lays out pages manually in physical coordinates, so its own
    // coordinate system must stay left-to-right. Each page restores the
    // localized direction for its contents.
    _scrollView.semanticContentAttribute = UISemanticContentAttributeForceLeftToRight;
    _scrollView.delegate = self;
    [_contentContainer addSubview:_scrollView];

    UISemanticContentAttribute pageDirection = _layoutIsRTL
        ? UISemanticContentAttributeForceRightToLeft
        : UISemanticContentAttributeForceLeftToRight;
    for (IMWPageView *page in _pages) {
        page.semanticContentAttribute = pageDirection;
        [_scrollView addSubview:page];
    }

    _progressView = [[IMWPageProgressView alloc] initWithColors:_accents];
    _progressView.translatesAutoresizingMaskIntoConstraints = NO;
    __weak typeof(self) weakSelf = self;
    _progressView.pageSelectedHandler = ^(NSUInteger page) {
        [weakSelf _scrollToPage:page];
    };
    [_contentContainer addSubview:_progressView];

    _closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _closeButton.translatesAutoresizingMaskIntoConstraints = NO;
    _closeButton.tintColor = [UIColor secondaryLabelColor];
    _closeButton.backgroundColor = [UIColor tertiarySystemFillColor];
    _closeButton.layer.cornerRadius = kIMWCloseButtonSize / 2;
    UIImageSymbolConfiguration *closeConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:15 weight:UIImageSymbolWeightSemibold];
    [_closeButton setImage:[UIImage systemImageNamed:@"xmark" withConfiguration:closeConfiguration] forState:UIControlStateNormal];
    [_closeButton addTarget:self action:@selector(_close) forControlEvents:UIControlEventTouchUpInside];
    _closeButton.accessibilityLabel = IMWLocalizedString(@"story.closeButton.accessibilityLabel", @"Accessibility label for the close button");
    [_contentContainer addSubview:_closeButton];

    // Anchor the chrome to the story's root safe area, not the container's.
    // The container gets transformed during the dismiss gesture; using its
    // safe area can make the header shift while the card moves.
    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [_scrollView.topAnchor constraintEqualToAnchor:_contentContainer.topAnchor],
        [_scrollView.bottomAnchor constraintEqualToAnchor:_contentContainer.bottomAnchor],
        [_scrollView.leadingAnchor constraintEqualToAnchor:_contentContainer.leadingAnchor],
        [_scrollView.trailingAnchor constraintEqualToAnchor:_contentContainer.trailingAnchor],

        [_closeButton.topAnchor constraintEqualToAnchor:safe.topAnchor constant:kIMWHeaderTop],
        [_closeButton.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:16],
        [_closeButton.widthAnchor constraintEqualToConstant:kIMWCloseButtonSize],
        [_closeButton.heightAnchor constraintEqualToAnchor:_closeButton.widthAnchor],

        [_progressView.leadingAnchor constraintEqualToAnchor:_closeButton.trailingAnchor constant:14],
        [_progressView.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-20],
        [_progressView.centerYAnchor constraintEqualToAnchor:_closeButton.centerYAnchor],
        [_progressView.heightAnchor constraintEqualToConstant:kIMWCloseButtonSize]
    ]];

    _feedbackGenerator = [UISelectionFeedbackGenerator new];

    _dismissController = [[IMWPullDownDismissController alloc] initWithView:self.view sheet:_sheetContainer];
    _dismissController.delegate = self;
    _dismissController.dragDelegate = self;

    _swipeOffGesture = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(_handleSwipeOffPan:)];
    _swipeOffGesture.delegate = self;
    _swipeOffGesture.maximumNumberOfTouches = 1;
    [self.view addGestureRecognizer:_swipeOffGesture];
}

- (NSArray<IMWPageView *> *)_buildPages {
    IMWDatabaseSnapshot *snapshot = self.snapshot;
    if (!snapshot) return @[];

    NSMutableArray<IMWPageView *> *pages = [NSMutableArray arrayWithArray:@[
        [[IMWMessageTotalsView alloc] initWithMessageStats:snapshot.messageStats year:snapshot.year inProgress:snapshot.isInProgress],
        [[IMWTopContactsView alloc] initWithContacts:snapshot.topContacts year:snapshot.year inProgress:snapshot.isInProgress],
        [[IMWTopEmojiView alloc] initWithTotal:snapshot.totalEmojiSent favorites:snapshot.topEmoji year:snapshot.year inProgress:snapshot.isInProgress],
        [[IMWMonthlyActivityView alloc] initWithMonthlyStats:snapshot.monthlyMessageStats year:snapshot.year inProgress:snapshot.isInProgress]
    ]];

    if (snapshot.longestContactStreak) {
        [pages addObject:[[IMWContactStreakView alloc] initWithStreak:snapshot.longestContactStreak year:snapshot.year inProgress:snapshot.isInProgress]];
    }

    [pages addObject:[[IMWYearComparisonView alloc] initWithSnapshot:snapshot]];
    [pages addObject:[[IMWSummaryView alloc] initWithSnapshot:snapshot]];
    return pages;
}

- (NSArray<UIColor *> *)_accentColorsForPages:(NSArray<IMWPageView *> *)pages {
    NSMutableArray<UIColor *> *accents = [NSMutableArray arrayWithCapacity:pages.count];
    for (IMWPageView *page in pages) {
        [accents addObject:page.accentColor];
    }
    return accents;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];

    CGFloat width = CGRectGetWidth(self.view.bounds);
    if (width <= 0) return;

    BOOL widthChanged = fabs(width - _pageWidth) > 0.5;
    _pageWidth = width;
    [self _layoutPages];
    if (widthChanged) {
        _scrollView.contentOffset = CGPointMake([self _contentOffsetForPage:_currentPage], 0);
    }
    [self _updateScrollEffects];
}

- (CGFloat)_contentOffsetForPage:(NSInteger)page {
    if (_pages.count == 0 || _pageWidth <= 0) return 0;
    page = MAX(0, MIN((NSInteger)_pages.count - 1, page));
    NSInteger physicalPage = _layoutIsRTL ? (NSInteger)_pages.count - 1 - page : page;
    return physicalPage * _pageWidth;
}

- (CGFloat)_logicalPageForContentOffsetX:(CGFloat)x {
    if (_pageWidth <= 0) return 0;
    CGFloat physicalPage = x / _pageWidth;
    if (!_layoutIsRTL) return physicalPage;
    return (CGFloat)(MAX(0, (NSInteger)_pages.count - 1)) - physicalPage;
}

- (CGFloat)_dismissDirection {
    return _layoutIsRTL ? 1.0 : -1.0;
}

- (void)_layoutPages {
    CGFloat height = CGRectGetHeight(self.view.bounds);
    UIEdgeInsets safe = self.view.safeAreaInsets;
    CGFloat top = safe.top + kIMWHeaderTop + kIMWCloseButtonSize + kIMWHeaderBottomGap;
    CGFloat bottom = height - safe.bottom - kIMWPageBottomInset;
    CGFloat pageHeight = MAX(1, bottom - top);
    CGFloat pageWidth = MAX(1, _pageWidth - kIMWPageInset * 2);
    NSUInteger pageCount = _pages.count;

    [_pages enumerateObjectsUsingBlock:^(IMWPageView *page, NSUInteger index, BOOL *stop) {
        NSUInteger slot = self->_layoutIsRTL ? pageCount - 1 - index : index;
        page.transform = CGAffineTransformIdentity;
        page.frame = CGRectMake(slot * self->_pageWidth + kIMWPageInset, top, pageWidth, pageHeight);
    }];

    _scrollView.contentSize = CGSizeMake(_pageWidth * _pages.count, height);
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self beginPresentation];
}

- (void)beginPresentation {
    if (_hasAppeared) return;

    [self.view layoutIfNeeded];
    _hasAppeared = YES;
    [self _settleOnPage];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    [self _updateScrollEffects];
}

- (void)scrollViewWillBeginDragging:(UIScrollView *)scrollView {
    [_feedbackGenerator prepare];
}

- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate {
    if (!decelerate) [self _settleOnPage];
}

- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
    [self _settleOnPage];
}

- (void)scrollViewDidEndScrollingAnimation:(UIScrollView *)scrollView {
    [self _settleOnPage];
}

- (void)_updateScrollEffects {
    if (_pageWidth <= 0 || _pages.count == 0) return;

    CGFloat page = [self _logicalPageForContentOffsetX:_scrollView.contentOffset.x];
    [_progressView setPage:page];

    if (_hasAppeared) {
        if (_swipeOffOverdrag > 0) {
            if (!_swipeOffHapticTriggered && _swipeOffOverdrag >= IMWSwipeOffThreshold(_pageWidth)) {
                _swipeOffHapticTriggered = YES;
                [_feedbackGenerator selectionChanged];
            }
        } else {
            NSInteger nearestPage = MAX(0, MIN((NSInteger)_pages.count - 1, (NSInteger)lround(page)));
            if (nearestPage != _currentPage) {
                _currentPage = nearestPage;
                [_feedbackGenerator selectionChanged];
            }
        }
    }

    CGFloat swipeOffProgress = IMWClamp(_swipeOffOverdrag / _pageWidth, 0, 1);
    _backdrop.alpha = 1 - swipeOffProgress;
    _progressView.alpha = 1 - swipeOffProgress;
    _closeButton.alpha = 1 - swipeOffProgress;

    [_pages enumerateObjectsUsingBlock:^(IMWPageView *pageView, NSUInteger index, BOOL *stop) {
        CGFloat distance = IMWClamp(page - (CGFloat)index, -1, 1);
        CGFloat magnitude = fabs(distance);
        CGFloat horizontalOffset = 0;
        BOOL swipingOffLastPage = index == self->_pages.count - 1 && self->_swipeOffOverdrag > 0;
        if (swipingOffLastPage) {
            distance = swipeOffProgress;
            magnitude = swipeOffProgress;
            horizontalOffset = [self _dismissDirection] * self->_swipeOffOverdrag;
        }
        CGFloat scale = 1 - kIMWPageScaleDrop * magnitude;

        CGAffineTransform transform = CGAffineTransformMakeScale(scale, scale);
        transform = CGAffineTransformConcat(transform, CGAffineTransformMakeTranslation(horizontalOffset, magnitude * kIMWPageLift));

        pageView.transform = transform;
        pageView.alpha = swipingOffLastPage ? 1 : 1 - kIMWPageAlphaDrop * magnitude;
        CGFloat parallaxDirection = self->_layoutIsRTL ? -1.0 : 1.0;
        pageView.contentView.transform = CGAffineTransformMakeTranslation(distance * kIMWContentParallax * parallaxDirection, 0);

        if (self->_hasAppeared && magnitude < kIMWPageAnimationThreshold) {
            [self _playPageIfNeeded:index];
        }
    }];

    [self _updateBackdropForPage:page];
}

- (void)_updateBackdropForPage:(CGFloat)page {
    if (_accents.count == 0) return;

    CGFloat clamped = IMWClamp(page, 0, (CGFloat)_accents.count - 1);
    NSInteger lower = (NSInteger)floor(clamped);
    NSInteger upper = MIN(lower + 1, (NSInteger)_accents.count - 1);
    CGFloat progress = clamped - (CGFloat)lower;

    _backdrop.accentColor = IMWBlendColors(_accents[lower], _accents[upper], progress, self.traitCollection);
}

- (void)_settleOnPage {
    if (_pageWidth <= 0 || _pages.count == 0) return;

    CGFloat pagePosition = [self _logicalPageForContentOffsetX:_scrollView.contentOffset.x];
    NSInteger page = (NSInteger)lround(pagePosition);
    if (fabs(pagePosition - (CGFloat)page) > 0.02) return;
    page = MAX(0, MIN((NSInteger)_pages.count - 1, page));

    _currentPage = page;

    [self _playPageIfNeeded:(NSUInteger)page];
    [self _preparePagesExcept:(NSUInteger)page];
}

- (void)_playPageIfNeeded:(NSUInteger)page {
    if (page >= _pages.count || [_animatedPages containsIndex:page]) return;

    [_animatedPages addIndex:page];
    [_pages[page] playAnimations];

    if (page == _pages.count - 1 && !_hasPlayedFinale) {
        _hasPlayedFinale = YES;
        _confetti = [IMWMessageEffect playConfettiBehindContentInView:_pages[page]];
    }
}

- (void)_preparePagesExcept:(NSUInteger)page {
    for (NSUInteger index = 0; index < _pages.count; index++) {
        if (index == page) continue;
        [_animatedPages removeIndex:index];
        [_pages[index] prepareForDisplay];
    }
}

- (void)_scrollToPage:(NSUInteger)page {
    if (_pageWidth <= 0 || page >= _pages.count) return;

    CGFloat offset = [self _contentOffsetForPage:(NSInteger)page];
    if (fabs(_scrollView.contentOffset.x - offset) < 0.5) return;
    [_scrollView setContentOffset:CGPointMake(offset, 0) animated:YES];
}

#pragma mark - Horizontal swipe-off dismissal

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    if (gestureRecognizer != _swipeOffGesture) return YES;
    if (_swipeOffDragging || _swipeOffSettling || _dismissController.isInteracting) return NO;
    if (_pageWidth <= 0 || _pages.count == 0) return NO;

    UIPanGestureRecognizer *pan = (UIPanGestureRecognizer *)gestureRecognizer;
    CGPoint velocity = [pan velocityInView:self.view];
    CGPoint translation = [pan translationInView:self.view];
    CGFloat horizontal = fabs(velocity.x);
    CGFloat vertical = fabs(velocity.y);
    if (horizontal < 1.0 && vertical < 1.0) {
        horizontal = fabs(translation.x);
        vertical = fabs(translation.y);
    }

    CGFloat directional = (horizontal >= 1.0 ? velocity.x : translation.x) * [self _dismissDirection];
    if (directional <= 0 || horizontal <= vertical * 1.15) return NO;

    // Only take over once the pager is settled on the last page.
    CGFloat position = [self _logicalPageForContentOffsetX:_scrollView.contentOffset.x];
    CGFloat lastPage = (CGFloat)(_pages.count - 1);
    if (fabs(position - lastPage) > 0.01) return NO;

    return YES;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    if (gestureRecognizer != _swipeOffGesture) return NO;
    return [otherGestureRecognizer isKindOfClass:UIPanGestureRecognizer.class] && [otherGestureRecognizer.view isKindOfClass:UIScrollView.class];
}

- (void)_handleSwipeOffPan:(UIPanGestureRecognizer *)gesture {
    switch (gesture.state) {
        case UIGestureRecognizerStateBegan:
            [self _beginSwipeOffWithGesture:gesture];
            break;
        case UIGestureRecognizerStateChanged: {
            if (!_swipeOffDragging) return;
            CGFloat overdrag = [self _dismissDirection] * [gesture translationInView:self.view].x;
            _swipeOffOverdrag = IMWClamp(overdrag, 0, _pageWidth);
            [self _updateScrollEffects];
            break;
        }
        case UIGestureRecognizerStateEnded:
            if (_swipeOffDragging) {
                [self _endSwipeOffWithVelocity:[gesture velocityInView:self.view].x];
            }
            break;
        case UIGestureRecognizerStateCancelled:
        case UIGestureRecognizerStateFailed:
            if (_swipeOffDragging) {
                [self _cancelSwipeOff];
            }
            break;
        default:
            break;
    }
}

- (void)_beginSwipeOffWithGesture:(UIPanGestureRecognizer *)gesture {
    _swipeOffDragging = YES;
    _swipeOffHapticTriggered = NO;
    [_feedbackGenerator prepare];
    _scrollView.scrollEnabled = NO;
    _scrollView.panGestureRecognizer.enabled = NO;

    // Pin the pager exactly to its last page so the card only follows the
    // horizontal overdrag from here on.
    if (_pageWidth > 0 && _pages.count > 0) {
        CGFloat lastOffset = [self _contentOffsetForPage:(NSInteger)_pages.count - 1];
        if (fabs(_scrollView.contentOffset.x - lastOffset) > 0.01) {
            _scrollView.contentOffset = CGPointMake(lastOffset, 0);
        }
    }

    _swipeOffInnerScrollView = [self _innerScrollViewForGesture:gesture];
    if (_swipeOffInnerScrollView) {
        _swipeOffInnerScrollView.scrollEnabled = NO;
        _swipeOffInnerScrollView.panGestureRecognizer.enabled = NO;
    }

    _swipeOffOverdrag = IMWClamp([self _dismissDirection] * [gesture translationInView:self.view].x, 0, _pageWidth);
    [self _updateScrollEffects];
}

- (void)_endSwipeOffWithVelocity:(CGFloat)velocityX {
    if (!_swipeOffDragging) return;
    _swipeOffDragging = NO;

    CGFloat threshold = IMWSwipeOffThreshold(_pageWidth);
    CGFloat minimumTravel = MAX(44.0, threshold * 0.35);
    CGFloat directionalVelocity = [self _dismissDirection] * velocityX;
    CGFloat projected = _swipeOffOverdrag + directionalVelocity * kIMWSwipeOffVelocityProjection;
    BOOL committed = _swipeOffOverdrag > threshold || (projected > threshold && _swipeOffOverdrag > minimumTravel);

    if (committed) {
        [self _commitSwipeOffWithVelocity:velocityX];
    } else {
        [self _cancelSwipeOff];
    }
}

- (void)_commitSwipeOffWithVelocity:(CGFloat)velocityX {
    _swipeOffSettling = YES;
    _swipeOffGesture.enabled = NO;
    _sheetContainer.userInteractionEnabled = NO;

    CGFloat target = _pageWidth;
    CGFloat remaining = MAX(1.0, target - _swipeOffOverdrag);
    CGFloat speed = MAX(0.0, [self _dismissDirection] * velocityX);
    CGFloat duration = MIN(0.30, MAX(0.18, remaining / MAX(800.0, speed)));

    [UIView animateWithDuration:duration delay:0 options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:^{
        self->_swipeOffOverdrag = target;
        [self _updateScrollEffects];
    } completion:^(BOOL finished) {
        [self _dismissWithAnimation:NO];
    }];
}

- (void)_cancelSwipeOff {
    _swipeOffDragging = NO;
    _swipeOffSettling = YES;

    [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionAllowUserInteraction animations:^{
        self->_swipeOffOverdrag = 0;
        [self _updateScrollEffects];
    } completion:^(BOOL finished) {
        self->_swipeOffSettling = NO;
        [self _restoreScrollViewsAfterSwipeOff];
    }];
}

- (void)_restoreScrollViewsAfterSwipeOff {
    UIScrollView *inner = _swipeOffInnerScrollView;
    _swipeOffInnerScrollView = nil;
    if (inner) {
        inner.scrollEnabled = YES;
        inner.panGestureRecognizer.enabled = YES;
    }

    _scrollView.scrollEnabled = YES;
    _scrollView.panGestureRecognizer.enabled = YES;

    [self _settleOnPage];
}

#pragma mark - Pull-down dismissal

- (BOOL)pullDownDismissControllerShouldBeginWithGesture:(UIPanGestureRecognizer *)gesture {
    return [self _canBeginDismissDragWithGesture:gesture];
}

- (void)pullDownDismissControllerDidBeginDraggingWithGesture:(UIPanGestureRecognizer *)gesture {
    [self _beginDismissDragWithGesture:gesture];
}

- (void)pullDownDismissControllerWillDismiss {
    _closeButton.enabled = NO;
}

- (void)pullDownDismissControllerDidCancel {
    [self _restoreScrollViewsAfterDismissDrag];
}

- (void)pullDownDismissControllerDidDismiss {
    [self _dismissWithAnimation:NO];
}

// Returns the page-level vertical scroll view under the gesture, if any. The
// horizontal pager is ignored: it belongs to page navigation, not to list
// scrolling inside a card.
- (UIScrollView *)_innerScrollViewForGesture:(UIGestureRecognizer *)gesture {
    CGPoint location = [gesture locationInView:self.view];
    UIView *view = [self.view hitTest:location withEvent:nil];

    while (view && view != self.view) {
        if ([view isKindOfClass:UIScrollView.class] && view != _scrollView) {
            return (UIScrollView *)view;
        }
        view = view.superview;
    }

    return nil;
}

- (BOOL)_canBeginDismissDragWithGesture:(UIPanGestureRecognizer *)gesture {
    // Don't take over while the pager is still between pages: let the
    // horizontal swipe finish instead of stopping it mid-flight.
    if (_pageWidth > 0 && _pages.count > 0) {
        CGFloat position = [self _logicalPageForContentOffsetX:_scrollView.contentOffset.x];
        if (fabs(position - (CGFloat)lround(position)) > 0.01) return NO;
    }

    // A list inside a card keeps ownership of the drag unless it is already
    // at the top; only then can a downward pull take over and dismiss.
    UIScrollView *inner = [self _innerScrollViewForGesture:gesture];
    if (inner) {
        CGFloat top = -inner.adjustedContentInset.top;
        if (inner.contentOffset.y > top + 1.0) return NO;
    }

    return YES;
}

- (void)_beginDismissDragWithGesture:(UIPanGestureRecognizer *)gesture {
    // Freeze both panes while the finger owns the vertical translation, and
    // pin the pager exactly to its page so nothing snaps on release. Disabling
    // the pan recognizers themselves stops any residual horizontal tracking.
    _scrollView.scrollEnabled = NO;
    _scrollView.panGestureRecognizer.enabled = NO;
    if (_pageWidth > 0 && _pages.count > 0) {
        NSInteger page = (NSInteger)lround([self _logicalPageForContentOffsetX:_scrollView.contentOffset.x]);
        page = MAX(0, MIN((NSInteger)_pages.count - 1, page));
        CGFloat pageOffset = [self _contentOffsetForPage:page];
        if (fabs(_scrollView.contentOffset.x - pageOffset) > 0.01) {
            _scrollView.contentOffset = CGPointMake(pageOffset, 0);
        }
    }

    _activeInnerScrollView = [self _innerScrollViewForGesture:gesture];

    // Remove any overscroll the list acquired before the vertical pan won;
    // otherwise the list and the card settle as two competing animations.
    if (_activeInnerScrollView) {
        CGFloat top = -_activeInnerScrollView.adjustedContentInset.top;
        _activeInnerScrollView.scrollEnabled = NO;
        _activeInnerScrollView.panGestureRecognizer.enabled = NO;
        if (_activeInnerScrollView.contentOffset.y < top) {
            [_activeInnerScrollView setContentOffset:CGPointMake(0, top) animated:NO];
        }
    }
}

- (void)_dismissWithAnimation:(BOOL)animated {
    if (self.dismissHandler) {
        self.dismissHandler(animated);
    } else {
        [self dismissViewControllerAnimated:animated completion:nil];
    }
}

- (void)_restoreScrollViewsAfterDismissDrag {
    UIScrollView *inner = _activeInnerScrollView;
    _activeInnerScrollView = nil;
    if (inner) {
        inner.scrollEnabled = YES;
        inner.panGestureRecognizer.enabled = YES;
    }

    _scrollView.scrollEnabled = YES;
    _scrollView.panGestureRecognizer.enabled = YES;

    [self _settleOnPage];
}

- (void)_close {
    [self _dismissWithAnimation:YES];
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return [UIDevice currentDevice].userInterfaceIdiom == UIUserInterfaceIdiomPad ? UIInterfaceOrientationMaskAll : UIInterfaceOrientationMaskPortrait;
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];

    if (previousTraitCollection.userInterfaceStyle != self.traitCollection.userInterfaceStyle) {
        [self _updateScrollEffects];
    }
}

@end
