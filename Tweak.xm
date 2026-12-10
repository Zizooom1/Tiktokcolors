#import <UIKit/UIKit.h>

static NSString * const kEnableNickKey = @"TTC_EnableNickColor";
static NSString * const kNickHexKey    = @"TTC_NickColorHex";
static NSString * const kEnableDescKey = @"TTC_EnableDescColor";
static NSString * const kDescHexKey    = @"TTC_DescColorHex";
static NSString * const kEnableTagKey  = @"TTC_EnableTagColor";
static NSString * const kTagHexKey     = @"TTC_TagColorHex";

static const NSInteger kTTCSectionViewTag = 987654;

static UIColor *ColorFromHex(NSString *hexString) {
    if (!hexString || hexString.length == 0) return nil;
    unsigned rgbValue = 0;
    NSScanner *scanner = [NSScanner scannerWithString:hexString];
    if ([hexString hasPrefix:@"#"]) [scanner setScanLocation:1];
    if (![scanner scanHexInt:&rgbValue]) return nil;
    return [UIColor colorWithRed:((rgbValue & 0xFF0000) >> 16)/255.0
                           green:((rgbValue & 0xFF00) >> 8)/255.0
                            blue:(rgbValue & 0xFF)/255.0
                           alpha:1.0];
}

static NSString *HexFromUIColor(UIColor *color) {
    if (!color) return @"#FFFFFF";
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if (![color getRed:&r green:&g blue:&b alpha:&a]) {
        CGFloat w = 0;
        if ([color getWhite:&w alpha:&a]) {
            r = g = b = w;
        }
    }
    return [NSString stringWithFormat:@"#%02lX%02lX%02lX",
            lroundf(r * 255.0f),
            lroundf(g * 255.0f),
            lroundf(b * 255.0f)];
}

static void ApplySimpleColor(UIView *view, UIColor *targetColor) {
    if (!view || !targetColor) return;

    if ([view respondsToSelector:@selector(setTextColor:)]) {
        [(id)view setTextColor:targetColor];
    }

    if ([view respondsToSelector:@selector(attributedText)] &&
        [view respondsToSelector:@selector(setAttributedText:)]) {
        NSAttributedString *attrText = [(id)view attributedText];
        if (attrText.length > 0) {
            NSMutableAttributedString *mutableAttr = [attrText mutableCopy];
            [mutableAttr addAttribute:NSForegroundColorAttributeName
                                value:targetColor
                                range:NSMakeRange(0, mutableAttr.length)];
            [(id)view setAttributedText:mutableAttr];
        }
    }

    for (UIView *subview in view.subviews) {
        ApplySimpleColor(subview, targetColor);
    }
}

static void ApplyDescriptionAndTagsColor(UIView *view, UIColor *descColor, UIColor *tagColor) {
    if (!view || (!descColor && !tagColor)) return;

    if (descColor && [view respondsToSelector:@selector(setTextColor:)]) {
        [(id)view setTextColor:descColor];
    }

    if ([view respondsToSelector:@selector(attributedText)] &&
        [view respondsToSelector:@selector(setAttributedText:)]) {
        NSAttributedString *attrText = [(id)view attributedText];
        if (attrText.length > 0) {
            NSMutableAttributedString *mutableAttr = [attrText mutableCopy];
            NSRange fullRange = NSMakeRange(0, mutableAttr.length);

            if (descColor) {
                [mutableAttr addAttribute:NSForegroundColorAttributeName
                                    value:descColor
                                    range:fullRange];
            }

            if (tagColor) {
                NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"[#@][^\\s#@]+"
                                                                                       options:0
                                                                                         error:nil];
                NSArray<NSTextCheckingResult *> *matches = [regex matchesInString:mutableAttr.string
                                                                          options:0
                                                                            range:fullRange];
                for (NSTextCheckingResult *match in matches) {
                    [mutableAttr addAttribute:NSForegroundColorAttributeName
                                        value:tagColor
                                        range:match.range];
                }
            }

            [(id)view setAttributedText:mutableAttr];
        }
    }

    for (UIView *subview in view.subviews) {
        ApplyDescriptionAndTagsColor(subview, descColor, tagColor);
    }
}

#pragma mark - واجهة إعدادات الألوان

@interface TTCSettingsViewController : UITableViewController <UIColorPickerViewControllerDelegate>
@property (nonatomic, assign) NSInteger activeColorSection;
@end

@implementation TTCSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"إعدادات الألوان";
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"تم"
                                                                              style:UIBarButtonItemStyleDone
                                                                             target:self
                                                                             action:@selector(dismissSettings)];
}

- (void)dismissSettings {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 4;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (section < 3) ? 2 : 1;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    switch (section) {
        case 0: return @"اسم الحساب (Nickname)";
        case 1: return @"وصف الفيديو (Description)";
        case 2: return @"الهاشتاقات والمنشن (# & @)";
        case 3: return @"خيارات إضافية";
        default: return nil;
    }
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 3) {
        return @"التغييرات تطبق تلقائياً بمجرد سحب الفيديو التالي.";
    }
    return nil;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];

    if (indexPath.section == 3) {
        cell.textLabel.text = @"إعادة الألوان الافتراضية";
        cell.textLabel.textColor = [UIColor systemRedColor];
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
        return cell;
    }

    NSString *enableKey = (indexPath.section == 0) ? kEnableNickKey : (indexPath.section == 1 ? kEnableDescKey : kEnableTagKey);
    NSString *hexKey    = (indexPath.section == 0) ? kNickHexKey    : (indexPath.section == 1 ? kDescHexKey    : kTagHexKey);

    if (indexPath.row == 0) {
        cell.textLabel.text = @"تفعيل التلوين";
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        UISwitch *toggle = [[UISwitch alloc] init];
        toggle.on = [defaults boolForKey:enableKey];
        toggle.tag = indexPath.section;
        [toggle addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = toggle;
    } else {
        cell.textLabel.text = @"اختيار اللون";
        NSString *hex = [defaults stringForKey:hexKey] ?: @"#FFD700";
        cell.detailTextLabel.text = hex;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;

        UIView *colorDot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 24, 24)];
        colorDot.layer.cornerRadius = 12;
        colorDot.layer.borderWidth = 1;
        colorDot.layer.borderColor = [UIColor systemGray3Color].CGColor;
        colorDot.backgroundColor = ColorFromHex(hex);
        cell.accessoryView = colorDot;
    }

    return cell;
}

- (void)switchChanged:(UISwitch *)sender {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSString *enableKey = (sender.tag == 0) ? kEnableNickKey : (sender.tag == 1 ? kEnableDescKey : kEnableTagKey);
    [defaults setBool:sender.isOn forKey:enableKey];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 3) {
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        [defaults setBool:YES forKey:kEnableNickKey];
        [defaults setObject:@"#FFD700" forKey:kNickHexKey];
        [defaults setBool:YES forKey:kEnableDescKey];
        [defaults setObject:@"#00E5FF" forKey:kDescHexKey];
        [defaults setBool:YES forKey:kEnableTagKey];
        [defaults setObject:@"#FF4081" forKey:kTagHexKey];
        [self.tableView reloadData];
        return;
    }

    if (indexPath.section < 3 && indexPath.row == 1) {
        self.activeColorSection = indexPath.section;
        NSString *hexKey = (indexPath.section == 0) ? kNickHexKey : (indexPath.section == 1 ? kDescHexKey : kTagHexKey);
        NSString *currentHex = [[NSUserDefaults standardUserDefaults] stringForKey:hexKey] ?: @"#FFD700";

        UIColorPickerViewController *picker = [[UIColorPickerViewController alloc] init];
        picker.selectedColor = ColorFromHex(currentHex) ?: [UIColor yellowColor];
        picker.supportsAlpha = NO;
        picker.delegate = self;
        [self presentViewController:picker animated:YES completion:nil];
    }
}

- (void)colorPickerViewControllerDidSelectColor:(UIColorPickerViewController *)viewController {
    NSString *hexKey = (self.activeColorSection == 0) ? kNickHexKey : (self.activeColorSection == 1 ? kDescHexKey : kTagHexKey);
    [[NSUserDefaults standardUserDefaults] setObject:HexFromUIColor(viewController.selectedColor) forKey:hexKey];
    [self.tableView reloadData];
}

- (void)colorPickerViewControllerDidFinish:(UIColorPickerViewController *)viewController {
    [self.tableView reloadData];
}

@end

#pragma mark - فتح الإعدادات وإضافتها في القائمة الجانبية تحت ASJTok

static UIWindow *GetMainAppWindow(void) {
    UIWindow *foundWindow = nil;
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if ([scene isKindOfClass:[UIWindowScene class]]) {
            UIWindowScene *windowScene = (UIWindowScene *)scene;
            for (UIWindow *window in windowScene.windows) {
                if (!window.hidden && window.windowLevel == UIWindowLevelNormal) {
                    if (window.isKeyWindow) return window;
                    foundWindow = window;
                }
            }
        }
    }
    return foundWindow;
}

@interface TTCMenuActionHandler : NSObject
+ (instancetype)shared;
- (void)openSettings;
@end

@implementation TTCMenuActionHandler

+ (instancetype)shared {
    static TTCMenuActionHandler *instance;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[TTCMenuActionHandler alloc] init];
    });
    return instance;
}

- (void)openSettings {
    UIWindow *window = GetMainAppWindow();
    UIViewController *rootVC = window.rootViewController;
    while (rootVC.presentedViewController) {
        rootVC = rootVC.presentedViewController;
    }
    if ([rootVC isKindOfClass:[UINavigationController class]]) {
        UIViewController *topVC = ((UINavigationController *)rootVC).topViewController;
        if ([topVC isKindOfClass:[TTCSettingsViewController class]]) return;
    }

    TTCSettingsViewController *settingsVC = [[TTCSettingsViewController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:settingsVC];
    [rootVC presentViewController:nav animated:YES completion:nil];
}

@end

static void ScanLabelsInView(UIView *view, UIView *ignoreSubtree, BOOL *foundTarget, CGFloat *maxBottomY, UIView *rootScroll) {
    if (!view || view == ignoreSubtree || view.hidden || view.alpha < 0.01) return;

    if ([view isKindOfClass:[UILabel class]]) {
        NSString *t = ((UILabel *)view).text;
        if (t.length > 0) {
            if ([t rangeOfString:@"ASJTok" options:NSCaseInsensitiveSearch].location != NSNotFound ||
                [t rangeOfString:@"ASJ tools" options:NSCaseInsensitiveSearch].location != NSNotFound ||
                [t isEqualToString:@"Settings and privacy"] ||
                [t isEqualToString:@"الإعدادات والخصوصية"]) {
                *foundTarget = YES;
            }
            CGRect rectInScroll = [view convertRect:view.bounds toView:rootScroll];
            CGFloat bottom = CGRectGetMaxY(rectInScroll);
            if (bottom > *maxBottomY && bottom < 3000) {
                *maxBottomY = bottom;
            }
        }
    }

    for (UIView *sub in view.subviews) {
        ScanLabelsInView(sub, ignoreSubtree, foundTarget, maxBottomY, rootScroll);
    }
}

static UIView *BuildTTCSectionView(CGFloat width) {
    UIView *sectionView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 96.0)];
    sectionView.tag = kTTCSectionViewTag;
    sectionView.backgroundColor = [UIColor clearColor];

    UIView *separator = [[UIView alloc] initWithFrame:CGRectMake(20, 6, width - 40, 0.5)];
    separator.backgroundColor = [UIColor separatorColor];
    [sectionView addSubview:separator];

    UILabel *headerLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 18, width - 40, 18)];
    headerLabel.text = @"TikTok Colors";
    headerLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    headerLabel.textColor = [UIColor secondaryLabelColor];
    [sectionView addSubview:headerLabel];

    UIButton *rowButton = [UIButton buttonWithType:UIButtonTypeSystem];
    rowButton.frame = CGRectMake(0, 40, width, 50);
    [rowButton addTarget:[TTCMenuActionHandler shared]
                  action:@selector(openSettings)
        forControlEvents:UIControlEventTouchUpInside];

    UIImageSymbolConfiguration *iconConfig = [UIImageSymbolConfiguration configurationWithPointSize:19 weight:UIImageSymbolWeightMedium];
    UIImageView *iconView = [[UIImageView alloc] initWithFrame:CGRectMake(20, 14, 22, 22)];
    iconView.image = [UIImage systemImageNamed:@"paintbrush.fill" withConfiguration:iconConfig];
    iconView.tintColor = [UIColor labelColor];
    iconView.contentMode = UIViewContentModeScaleAspectFit;
    iconView.userInteractionEnabled = NO;
    [rowButton addSubview:iconView];

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(56, 14, width - 96, 22)];
    titleLabel.text = @"TikTokColors";
    titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
    titleLabel.textColor = [UIColor labelColor];
    titleLabel.userInteractionEnabled = NO;
    [rowButton addSubview:titleLabel];

    UIImageSymbolConfiguration *chevConfig = [UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightSemibold];
    UIImageView *chevronView = [[UIImageView alloc] initWithFrame:CGRectMake(width - 34, 18, 14, 14)];
    chevronView.image = [UIImage systemImageNamed:@"chevron.right" withConfiguration:chevConfig];
    chevronView.tintColor = [UIColor tertiaryLabelColor];
    chevronView.contentMode = UIViewContentModeScaleAspectFit;
    chevronView.userInteractionEnabled = NO;
    [rowButton addSubview:chevronView];

    [sectionView addSubview:rowButton];
    return sectionView;
}

static void AttachTTCToSideMenuScrollView(UIScrollView *scrollView) {
    CGFloat width = scrollView.bounds.size.width;
    if (width < 200 || width > 420) return;

    UIView *existingSection = [scrollView viewWithTag:kTTCSectionViewTag];
    BOOL foundTarget = NO;
    CGFloat maxBottomY = 0;

    ScanLabelsInView(scrollView, existingSection, &foundTarget, &maxBottomY, scrollView);

    if (!foundTarget || maxBottomY <= 100) return;

    if (!existingSection) {
        existingSection = BuildTTCSectionView(width);
        [scrollView addSubview:existingSection];
    }

    CGFloat targetY = maxBottomY + 24.0;
    existingSection.frame = CGRectMake(0, targetY, width, 96.0);
    [scrollView bringSubviewToFront:existingSection];

    CGFloat neededHeight = targetY + 115.0;
    if (scrollView.contentSize.height < neededHeight) {
        scrollView.contentSize = CGSizeMake(scrollView.contentSize.width, neededHeight);
    }
}

%hook UIScrollView
- (void)layoutSubviews {
    %orig;
    AttachTTCToSideMenuScrollView(self);
}
%end

#pragma mark - هوكس تلوين النكنيم والوصف والهاشتاقات

@interface AWEPlayInteractionAuthorElement : NSObject
@property (nonatomic, strong) UIView *view;
@end

@interface AWEPlayInteractionDescriptionElement : NSObject
@property (nonatomic, strong) UIView *view;
@end

%hook AWEPlayInteractionAuthorElement
- (void)viewDidLoad {
    %orig;
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if ([d boolForKey:kEnableNickKey]) {
        ApplySimpleColor(self.view, ColorFromHex([d stringForKey:kNickHexKey]));
    }
}
- (void)updateWithModel:(id)model {
    %orig;
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if ([d boolForKey:kEnableNickKey]) {
        ApplySimpleColor(self.view, ColorFromHex([d stringForKey:kNickHexKey]));
    }
}
%end

%hook AWEPlayInteractionDescriptionElement
- (void)viewDidLoad {
    %orig;
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    UIColor *descColor = [d boolForKey:kEnableDescKey] ? ColorFromHex([d stringForKey:kDescHexKey]) : nil;
    UIColor *tagColor  = [d boolForKey:kEnableTagKey]  ? ColorFromHex([d stringForKey:kTagHexKey])  : nil;
    ApplyDescriptionAndTagsColor(self.view, descColor, tagColor);
}
- (void)updateWithModel:(id)model {
    %orig;
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    UIColor *descColor = [d boolForKey:kEnableDescKey] ? ColorFromHex([d stringForKey:kDescHexKey]) : nil;
    UIColor *tagColor  = [d boolForKey:kEnableTagKey]  ? ColorFromHex([d stringForKey:kTagHexKey])  : nil;
    ApplyDescriptionAndTagsColor(self.view, descColor, tagColor);
}
%end

%ctor {
    [[NSUserDefaults standardUserDefaults] registerDefaults:@{
        kEnableNickKey: @YES,
        kNickHexKey:    @"#FFD700",
        kEnableDescKey: @YES,
        kDescHexKey:    @"#00E5FF",
        kEnableTagKey:  @YES,
        kTagHexKey:     @"#FF4081"
    }];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UIWindow *window = GetMainAppWindow();
        if (window) {
            UITapGestureRecognizer *threeTap = [[UITapGestureRecognizer alloc] initWithTarget:[TTCMenuActionHandler shared] action:@selector(openSettings)];
            threeTap.numberOfTouchesRequired = 3;
            [window addGestureRecognizer:threeTap];
        }
    });
}
