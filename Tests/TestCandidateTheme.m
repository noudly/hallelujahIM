#import "CandidateTheme.h"
#import <XCTest/XCTest.h>
#import <math.h>

// The palette stores sRGB hex colors. Check contrast for the new skins without
// changing the established palettes.
static double LinearChannel(NSUInteger channel) {
    double srgb = channel / 255.0;
    return srgb <= 0.04045 ? srgb / 12.92 : pow((srgb + 0.055) / 1.055, 2.4);
}

static double RelativeLuminance(NSUInteger color) {
    return 0.2126 * LinearChannel((color >> 16) & 0xFF) + 0.7152 * LinearChannel((color >> 8) & 0xFF) +
           0.0722 * LinearChannel(color & 0xFF);
}

static double ContrastRatio(NSUInteger firstColor, NSUInteger secondColor) {
    double first = RelativeLuminance(firstColor);
    double second = RelativeLuminance(secondColor);
    return (MAX(first, second) + 0.05) / (MIN(first, second) + 0.05);
}

@interface TestCandidateTheme : XCTestCase
@end

@implementation TestCandidateTheme

- (void)testAllSkinIDs {
    XCTAssertEqualObjects(
        [CandidateTheme allSkinIDs],
        (@[ @"classic", @"verdant", @"carbon", @"graphite", @"matrix", @"tangerine", @"paper", @"aubergine", @"midnight" ]));
}

- (void)testDefaultSkinIsMatrix {
    XCTAssertEqualObjects([CandidateTheme defaultSkinID], @"matrix");
}

- (void)testThemeForKnownSkin {
    XCTAssertEqualObjects([CandidateTheme themeForSkinID:@"matrix"].skinID, @"matrix");
    XCTAssertEqual([CandidateTheme themeForSkinID:@"matrix"].backgroundColor, 0x1B2530);
    XCTAssertEqual([CandidateTheme themeForSkinID:@"tangerine"].borderColor, 0xFF7A1E);
}

// Unknown and nil fall back to the default skin, so a stale preference value
// can never render an all-black palette.
- (void)testThemeForUnknownSkinFallsBackToDefault {
    XCTAssertEqualObjects([CandidateTheme themeForSkinID:@"nope"].skinID, [CandidateTheme defaultSkinID]);
    XCTAssertEqualObjects([CandidateTheme themeForSkinID:nil].skinID, [CandidateTheme defaultSkinID]);
}

// Every skin must paint a visible highlight: the pill differs from the
// background and the active word differs from the pill.
- (void)testEverySkinHasVisibleHighlight {
    for (NSString *skinID in [CandidateTheme allSkinIDs]) {
        CandidateTheme *theme = [CandidateTheme themeForSkinID:skinID];
        XCTAssertNotEqual(theme.pillColor, theme.backgroundColor, @"%@", skinID);
        XCTAssertNotEqual(theme.wordActiveColor, theme.pillColor, @"%@", skinID);
        XCTAssertGreaterThan(theme.cornerRadius, 0, @"%@", skinID);
    }
}

- (void)testNewSkinsHaveReadableText {
    for (NSString *skinID in @[ @"paper", @"aubergine", @"midnight" ]) {
        CandidateTheme *theme = [CandidateTheme themeForSkinID:skinID];
        XCTAssertEqualObjects(theme.skinID, skinID);
        // Candidate words, numbers, the active cell, and the Preferences preview.
        XCTAssertGreaterThanOrEqual(ContrastRatio(theme.wordColor, theme.backgroundColor), 4.5, @"%@", skinID);
        XCTAssertGreaterThanOrEqual(ContrastRatio(theme.numberColor, theme.backgroundColor), 4.5, @"%@", skinID);
        XCTAssertGreaterThanOrEqual(ContrastRatio(theme.wordActiveColor, theme.pillColor), 4.5, @"%@", skinID);
        XCTAssertGreaterThanOrEqual(ContrastRatio(theme.numberActiveColor, theme.pillColor), 4.5, @"%@", skinID);
        XCTAssertGreaterThanOrEqual(ContrastRatio(theme.wordActiveColor, theme.backgroundColor), 4.5, @"%@", skinID);
    }
}

- (void)testSkinsAreVisuallyDistinct {
    CandidateTheme *verdant = [CandidateTheme themeForSkinID:@"verdant"];
    CandidateTheme *carbon = [CandidateTheme themeForSkinID:@"carbon"];
    XCTAssertLessThan(carbon.backgroundColor, 0x400000);
    XCTAssertGreaterThan(verdant.backgroundColor, 0x800000);
}

@end
