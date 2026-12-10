#import <UIKit/UIKit.h>

static NSString * const kEnableNickKey = @"TTC_EnableNickColor";
static NSString * const kNickHexKey    = @"TTC_NickColorHex";
static NSString * const kEnableDescKey = @"TTC_EnableDescColor";
static NSString * const kDescHexKey    = @"TTC_DescColorHex";
static NSString * const kEnableTagKey  = @"TTC_EnableTagColor";
static NSString * const kTagHexKey     = @"TTC_TagColorHex";
static NSString * const kHideGearKey   = @"TTC_HideGearButton";
static NSString * const kGearPosXKey   = @"TTC_GearPosX";
static NSString * const kGearPosYKey   = @"TTC_GearPosY";

// تحويل Hex إلى UIColor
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

// تحويل UIColor إلى Hex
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

// تلوين النكنيم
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

// تلوين الوصف والهاشتاقات كل واحد بلونه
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

#pragma mark - واجهة الإعدادات داخل التيك توك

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
        case 3: return @"أيقونة الإعدادات العائمة";
        default: return nil;
    }
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 3) {
        return @"ملاحظة: إذا أخفيت الأيقونة، المس الشاشة بـ 3 أصابع في أي وقت لإظهارها مرة ثانية. التغييرات تطبق مع سحب الفيديو التالي.";
    }
    return nil;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];

    if (indexPath.section == 3) {
        cell.textLabel.text = @"إخفاء أيقونة الترس العائمة";
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        UISwitch *toggle = [[UISwitch alloc] init];
        toggle.on = [defaults boolForKey:kHideGearKey];
        toggle.tag = 99;
        [toggle addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = toggle;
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
    if (sender.tag == 99) {
        [defaults setBool:sender.isOn forKey:kHideGearKey];
        [[NSNotificationCenter defaultCenter] postNotificationName:@"TTCToggleGearVisibility" object:nil];
        return;
    }

    NSString *enableKey = (sender.tag == 0) ? kEnableNickKey : (sender.tag == 1 ? kEnableDescKey : kEnableTagKey);
    [defaults setBool:sender.isOn forKey:enableKey];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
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

#pragma mark - أيقونة الإعدادات العائمة

static UIButton *gFloatingGearButton = nil;

static UIWindow *GetActiveKeyWindow(void) {
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (scene.activationState == UISceneActivationStateForegroundActive && [scene isKindOfClass:[UIWindowScene class]]) {
            for (UIWindow *window in ((UIWindowScene *)scene).windows) {
                if (window.isKeyWindow) return window;
            }
        }
    }
    return nil;
}

@interface TTCFloatingHandler : NSObject
+ (instancetype)shared;
- (void)setupFloatingGear;
@end

@implementation TTCFloatingHandler

+ (instancetype)shared {
    static TTCFloatingHandler *instance;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[TTCFloatingHandler alloc] init];
    });
    return instance;
}

- (void)setupFloatingGear {
    UIWindow *window = GetActiveKeyWindow();
    if (!window || gFloatingGearButton) return;

    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    CGFloat savedX = [defaults floatForKey:kGearPosXKey];
    CGFloat savedY = [defaults floatForKey:kGearPosYKey];
    if (savedX <= 0) savedX = window.bounds.size.width - 58;
    if (savedY <= 0) savedY = 140;

    gFloatingGearButton = [UIButton buttonWithType:UIButtonTypeSystem];
    gFloatingGearButton.frame = CGRectMake(savedX, savedY, 44, 44);
    gFloatingGearButton.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.65];
    gFloatingGearButton.tintColor = [UIColor whiteColor];
    gFloatingGearButton.layer.cornerRadius = 22;
    gFloatingGearButton.layer.borderWidth = 1.2;
    gFloatingGearButton.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.3].CGColor;
    gFloatingGearButton.hidden = [defaults boolForKey:kHideGearKey];

    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:20 weight:UIImageSymbolWeightMedium];
    [gFloatingGearButton setImage:[UIImage systemImageNamed:@"paintbrush.fill" withConfiguration:config] forState:UIControlStateNormal];

    [gFloatingGearButton addTarget:self action:@selector(openSettings) forControlEvents:UIControlEventTouchUpInside];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [gFloatingGearButton addGestureRecognizer:pan];

    UITapGestureRecognizer *threeFingerTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(toggleGearByGesture)];
    threeFingerTap.numberOfTouchesRequired = 3;
    [window addGestureRecognizer:threeFingerTap];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(updateGearVisibility) name:@"TTCToggleGearVisibility" object:nil];

    [window addSubview:gFloatingGearButton];
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    UIView *superview = gFloatingGearButton.superview;
    CGPoint translation = [pan translationInView:superview];
    CGPoint newCenter = CGPointMake(gFloatingGearButton.center.x + translation.x,
                                    gFloatingGearButton.center.y + translation.y);

    newCenter.x = MAX(26, MIN(superview.bounds.size.width - 26, newCenter.x));
    newCenter.y = MAX(60, MIN(superview.bounds.size.height - 60, newCenter.y));

    gFloatingGearButton.center = newCenter;
    [pan setTranslation:CGPointZero inView:superview];

    if (pan.state == UIGestureRecognizerStateEnded) {
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        [defaults setFloat:gFloatingGearButton.frame.origin.x forKey:kGearPosXKey];
        [defaults setFloat:gFloatingGearButton.frame.origin.y forKey:kGearPosYKey];
    }
}

- (void)toggleGearByGesture {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    BOOL currentHide = [defaults boolForKey:kHideGearKey];
    [defaults setBool:!currentHide forKey:kHideGearKey];
    [self updateGearVisibility];
}

- (void)updateGearVisibility {
    gFloatingGearButton.hidden = [[NSUserDefaults standardUserDefaults] boolForKey:kHideGearKey];
}

- (void)openSettings {
    UIWindow *window = GetActiveKeyWindow();
    UIViewController *rootVC = window.rootViewController;
    while (rootVC.presentedViewController) {
        rootVC = rootVC.presentedViewController;
    }

    TTCSettingsViewController *settingsVC = [[TTCSettingsViewController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:settingsVC];
    [rootVC presentViewController:nav animated:YES completion:nil];
}

@end

#pragma mark - هوكس التيك توك (التلوين والتشغيل)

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
    // القيم الافتراضية لأول تشغيل
    [[NSUserDefaults standardUserDefaults] registerDefaults:@{
        kEnableNickKey: @YES,
        kNickHexKey:    @"#FFD700",
        kEnableDescKey: @YES,
        kDescHexKey:    @"#00E5FF",
        kEnableTagKey:  @YES,
        kTagHexKey:     @"#FF4081",
        kHideGearKey:   @NO
    }];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [[TTCFloatingHandler shared] setupFloatingGear];
    });
}
