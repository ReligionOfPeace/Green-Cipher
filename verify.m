#import <AppKit/AppKit.h>
#import <ScreenSaver/ScreenSaver.h>
#include <unistd.h>
static NSData *capture(ScreenSaverView *v, int w, int h, int *green) {
  NSBitmapImageRep *bm = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:w pixelsHigh:h bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:32];
  NSGraphicsContext *gc=[NSGraphicsContext graphicsContextWithBitmapImageRep:bm];
  [NSGraphicsContext saveGraphicsState];
  NSGraphicsContext.currentContext=gc;
  [v drawRect:v.bounds];
  [NSGraphicsContext restoreGraphicsState];
  *green=0;
  uint8_t *p=bm.bitmapData;
  for (int y=0;y<h;y++) for (int x=0;x<w;x++) {
    uint8_t *v=p+y*bm.bytesPerRow+x*4;
    if(v[1]>35 && v[1]>v[0]+20 && v[1]>v[2]+10) ++*green;
  }
  return [bm representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
}
int main(int argc,const char *argv[]) {
  @autoreleasepool {
    if (argc!=2) return 1;
    [NSApplication sharedApplication];
    NSBundle *b=[NSBundle bundleWithPath:@(argv[1])];
    NSError *e=nil;
    if (![b loadAndReturnError:&e]) { NSLog(@"%@",e); return 2; }
    Class cls=b.principalClass;
    if (![cls isSubclassOfClass:ScreenSaverView.class]) return 3;
    for (int preview=0;preview<2;preview++) {
      int w=preview?420:1280,h=preview?260:720;
      ScreenSaverView *v=[[cls alloc] initWithFrame:NSMakeRect(0,0,w,h) isPreview:preview];
      [v startAnimation];
      int a,b,c;
      NSData *before=capture(v,w,h,&a);
      for (int frame=0;frame<22;frame++) {
        usleep(34000);
        [v animateOneFrame];
      }
      NSData *after=capture(v,w,h,&b);
      [v stopAnimation];
      [v animateOneFrame];
      NSData *halted=capture(v,w,h,&c);
      printf("%s green_pixels=%d -> %d frame_changed=%s stop_holds_frame=%s\n",
        preview?"preview":"full",a,b,[before isEqualToData:after]?"no":"yes",[after isEqualToData:halted]?"yes":"no");
      if (a<500||b<500||[before isEqualToData:after]||![after isEqualToData:halted]) return 4;
      if (!preview && ![after writeToFile:@"Green Cipher Preview.png" atomically:YES]) return 5;
    }
  }
  return 0;
}
