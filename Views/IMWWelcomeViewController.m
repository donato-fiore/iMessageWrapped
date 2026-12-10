#import "IMWWelcomeViewController.h"
#import "IMWContainerViewController.h"
#import "../Database/IMWDatabaseSnapshot.h"

@implementation IMWWelcomeViewController {
    UIView *_container;
    UILabel *_titleLabel;
    UILabel *_subtitleLabel;
    UIButton *_actionButton;
}

- (void)viewDidLoad {
    [super viewDidLoad];

    self.view.backgroundColor = [UIColor systemBackgroundColor];

    [self _configureSubviews];
}

- (void)_configureSubviews {
    _container = [[UIView alloc] initWithFrame:CGRectZero];
    _container.translatesAutoresizingMaskIntoConstraints = NO;
    [[self view] addSubview:_container];

    _titleLabel = [[UILabel alloc] init];
    _titleLabel.text = @"iMessage Wrapped"; // @TODO: Localize
    _titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _titleLabel.font = [UIFont boldSystemFontOfSize:26];
    [_container addSubview:_titleLabel];

    _subtitleLabel = [[UILabel alloc] init];
    _subtitleLabel.text = self.snapshot.isInProgress
        ? @"This year, in progress" // @TODO: Localize
        : [NSString stringWithFormat:@"%ld in review", (long)self.snapshot.year]; // @TODO: Localize
    _subtitleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _subtitleLabel.numberOfLines = 0;
    _subtitleLabel.font = [UIFont systemFontOfSize:18];
    [_container addSubview:_subtitleLabel];

    _actionButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _actionButton.translatesAutoresizingMaskIntoConstraints = NO;
    [_actionButton setTitle:@"START" forState:UIControlStateNormal]; // @TODO: Localize
    [_actionButton setImage:[UIImage systemImageNamed:@"play.fill"] forState:UIControlStateNormal];
    [_actionButton addTarget:self action:@selector(_actionButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
    _actionButton.tintColor = [UIColor systemBlueColor];
    _actionButton.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
    [_container addSubview:_actionButton];

    [NSLayoutConstraint activateConstraints:@[
        [_container.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [_container.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],
        [_container.widthAnchor constraintEqualToAnchor:self.view.widthAnchor multiplier:0.8],
        [_container.heightAnchor constraintEqualToConstant:200],
        
        [_titleLabel.topAnchor constraintEqualToAnchor:_container.topAnchor],
        [_titleLabel.centerXAnchor constraintEqualToAnchor:_container.centerXAnchor],

        [_subtitleLabel.topAnchor constraintEqualToAnchor:_titleLabel.bottomAnchor constant:12],
        [_subtitleLabel.centerXAnchor constraintEqualToAnchor:_container.centerXAnchor],

        [_actionButton.topAnchor constraintEqualToAnchor:_subtitleLabel.bottomAnchor constant:24],
        [_actionButton.centerXAnchor constraintEqualToAnchor:_container.centerXAnchor]
    ]];

}

- (void)_actionButtonTapped:(UIButton *)sender {
    IMWContainerViewController *story = [[IMWContainerViewController alloc] init];
    story.snapshot = self.snapshot;
    story.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:story animated:YES completion:nil];

}

@end
