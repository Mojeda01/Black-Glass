#include "bufferingLayer.h"

#include <GLFW/glfw3.h>
#define GLFW_EXPOSE_NATIVE_COCOA
#include <GLFW/glfw3native.h>

#import <Cocoa/Cocoa.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>

#include <algorithm>
#include <cmath>

namespace
{
    constexpr double FADE_IN_SECONDS = 0.4;
    constexpr double FADE_OUT_SECONDS = 0.35;
    constexpr double DEFAULT_FRAME_SECONDS = 0.03;

    CALayer* g_overlay = nil;

    double frameSeconds(CGImageSourceRef source)
    {
        double seconds = DEFAULT_FRAME_SECONDS;
        CFDictionaryRef properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nullptr);
        if (properties)
        {
            NSDictionary* gif = ((NSDictionary*)properties)[(NSString*)kCGImagePropertyGIFDictionary];
            NSNumber* delay = gif[(NSString*)kCGImagePropertyGIFUnclampedDelayTime];
            if (delay && delay.doubleValue > 0.0)
            {
                seconds = delay.doubleValue;
            }
            CFRelease(properties);
        }
        return seconds;
    }
}

bool startBufferingLayer(GLFWwindow* window, const char* path)
{
    if (g_overlay)
    {
        return true;
    }

    @autoreleasepool
    {
        NSWindow* cocoaWindow = glfwGetCocoaWindow(window);
        NSView* view = cocoaWindow.contentView;
        CALayer* host = view.layer;
        if (!host)
        {
            return false;
        }

        NSURL* url = [NSURL fileURLWithPath:[NSString stringWithUTF8String:path]];
        CGImageSourceRef source = CGImageSourceCreateWithURL((CFURLRef)url, nullptr);
        if (!source)
        {
            return false;
        }

        NSDictionary* options = @{ (NSString*)kCGImageSourceShouldCacheImmediately : @YES };
        NSMutableArray* frames = [NSMutableArray array];
        const size_t count = CGImageSourceGetCount(source);
        CGFloat width = 0.0;
        CGFloat height = 0.0;
        for (size_t i = 0; i < count; i++)
        {
            CGImageRef image = CGImageSourceCreateImageAtIndex(source, i, (CFDictionaryRef)options);
            if (!image)
            {
                continue;
            }
            width = static_cast<CGFloat>(CGImageGetWidth(image));
            height = static_cast<CGFloat>(CGImageGetHeight(image));
            [frames addObject:(id)image];
            CGImageRelease(image);
        }
        const double loopSeconds = frameSeconds(source) * static_cast<double>(frames.count);
        CFRelease(source);
        if (frames.count == 0 || width <= 0.0 || height <= 0.0)
        {
            return false;
        }

        const CGRect bounds = NSRectToCGRect(view.bounds);
        const CGFloat backing = std::max<CGFloat>(cocoaWindow.backingScaleFactor, 1.0);
        const CGFloat scale = std::min<CGFloat>(1.0 / backing,
                                                std::min<CGFloat>(bounds.size.width / width, bounds.size.height / height));
        NSDictionary* noActions = @{ @"bounds" : [NSNull null], @"position" : [NSNull null] };

        [CATransaction begin];
        [CATransaction setDisableActions:YES];

        CALayer* overlay = [CALayer layer];
        overlay.actions = noActions;
        overlay.frame = bounds;
        overlay.autoresizingMask = kCALayerWidthSizable | kCALayerHeightSizable;
        overlay.zPosition = 1000.0;
        overlay.opaque = YES;
        CGColorRef black = CGColorCreateGenericRGB(0.0, 0.0, 0.0, 1.0);
        overlay.backgroundColor = black;
        CGColorRelease(black);

        CALayer* pane = [CALayer layer];
        pane.actions = noActions;
        pane.bounds = CGRectMake(0.0, 0.0, width * scale, height * scale);
        pane.position = CGPointMake(bounds.size.width * 0.5, bounds.size.height * 0.5);
        pane.autoresizingMask = kCALayerMinXMargin | kCALayerMaxXMargin | kCALayerMinYMargin | kCALayerMaxYMargin;
        pane.contentsGravity = kCAGravityResize;
        pane.contents = frames[0];

        CAKeyframeAnimation* loop = [CAKeyframeAnimation animationWithKeyPath:@"contents"];
        loop.values = frames;
        loop.calculationMode = kCAAnimationDiscrete;
        loop.duration = loopSeconds;
        loop.repeatCount = HUGE_VALF;
        loop.removedOnCompletion = NO;
        [pane addAnimation:loop forKey:@"loop"];

        CABasicAnimation* fadeIn = [CABasicAnimation animationWithKeyPath:@"opacity"];
        fadeIn.fromValue = @0.0;
        fadeIn.toValue = @1.0;
        fadeIn.duration = FADE_IN_SECONDS;
        [pane addAnimation:fadeIn forKey:@"fadeIn"];

        [overlay addSublayer:pane];
        [host addSublayer:overlay];
        [CATransaction commit];
        [CATransaction flush];

        g_overlay = [overlay retain];
    }
    return true;
}

void stopBufferingLayer()
{
    if (!g_overlay)
    {
        return;
    }

    @autoreleasepool
    {
        CALayer* overlay = [g_overlay autorelease];
        g_overlay = nil;

        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        [CATransaction setCompletionBlock:^{
            [overlay removeFromSuperlayer];
        }];
        CABasicAnimation* fadeOut = [CABasicAnimation animationWithKeyPath:@"opacity"];
        fadeOut.fromValue = @1.0;
        fadeOut.toValue = @0.0;
        fadeOut.duration = FADE_OUT_SECONDS;
        overlay.opaque = NO;
        overlay.opacity = 0.0f;
        [overlay addAnimation:fadeOut forKey:@"fadeOut"];
        [CATransaction commit];
        [CATransaction flush];
    }
}
