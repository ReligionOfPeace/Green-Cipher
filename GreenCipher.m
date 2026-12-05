#import <AppKit/AppKit.h>
#import <CoreText/CoreText.h>
#import <ScreenSaver/ScreenSaver.h>
#import <QuartzCore/QuartzCore.h>
#include <stdint.h>
#include <math.h>
enum { MaxCols = 384, MaxTail = 38, Bands = 17 };
typedef struct { float head, speed, pause, weight; uint8_t tail, glyph[MaxTail]; } Stream;
static const UniChar alphabet[] = {0x30A2,0x30AB,0x30B5,0x30BF,0x30CA,0x30CF,0x30DE,0x30E4,0x30E9,0x30EF,0x30F2,0x30F3,0x30AF,0x30B1,0x30B3,0x30BB,0x30C4,0x30C8,0x30CD,0x30CE,0x30D2,0x30DB,0x30DF,0x30E2,0x30E6,0x30E8,0x30ED,'0','1','2','3','4','5','6','7','8','9',':','+','=','*'};
enum { Symbols = sizeof(alphabet)/sizeof(alphabet[0]) };
static uint32_t advance(uint32_t *s) { uint32_t x=*s; x^=x<<13; x^=x>>17; x^=x<<5; return *s=x; }
static float unit(uint32_t *s) { return (advance(s)>>8)*(1.0f/16777216.0f); }

@interface GreenCipherView : ScreenSaverView {
  Stream _streams[MaxCols];
  uint32_t _seed;
  CGFloat _stepX, _stepY, _baseline;
  NSSize _lastSize;
  int _cols, _rows;
  CFTimeInterval _lastTick;
  CTFontRef _font;
  CGGlyph _glyphs[Symbols];
  CGSize _advances[Symbols];
  BOOL _running;
  CGGlyph _bandGlyphs[Bands][MaxCols*MaxTail];
  CGPoint _bandPoints[Bands][MaxCols*MaxTail];
}
@end

@implementation GreenCipherView
- (instancetype)initWithFrame:(NSRect)frame isPreview:(BOOL)preview {
  self=[super initWithFrame:frame isPreview:preview];
  if (self) {
    _seed=arc4random()|1u;
    self.animationTimeInterval=1.0/30.0;
  }
  return self;
}
- (void)dealloc { if (_font) CFRelease(_font); }
- (BOOL)isOpaque { return YES; }
+ (BOOL)performGammaFade { return NO; }
- (void)reset:(Stream *)s initially:(BOOL)initial {
  s->speed=6.0f+16.0f*unit(&_seed);
  s->tail=9+advance(&_seed)%28;
  s->head=initial ? unit(&_seed)*(_rows+12)-12 : -2;
  s->pause=initial ? 0 : .12f+1.35f*unit(&_seed);
  s->weight=.50f+.48f*unit(&_seed);
  for (int j=0;j<MaxTail;j++) s->glyph[j]=advance(&_seed)%Symbols;
}
- (void)layoutRain {
  NSSize size=self.bounds.size;
  if (_font && NSEqualSizes(_lastSize,size)) return;
  _lastSize=size;
  CGFloat px=self.isPreview ? fmax(9,fmin(15,size.height/30)) : fmax(15,fmin(24,size.height/55));
  _stepX=ceil(px*1.10);
  _stepY=ceil(px*1.21);
  _cols=fmin(MaxCols,ceil(size.width/_stepX)+1);
  _rows=ceil(size.height/_stepY)+1;
  if (_font) CFRelease(_font);
  _font=CTFontCreateWithName(CFSTR("HiraginoSans-W3"),px,NULL);
  CTFontGetGlyphsForCharacters(_font,alphabet,_glyphs,Symbols);
  for (int j=0;j<Symbols;j++) {
    if (!_glyphs[j]) { UniChar c='0'+j%10; CTFontGetGlyphsForCharacters(_font,&c,&_glyphs[j],1); }
  }
  CTFontGetAdvancesForGlyphs(_font,kCTFontOrientationHorizontal,_glyphs,_advances,Symbols);
  _baseline=fmax(2,(_stepY-CTFontGetAscent(_font)-CTFontGetDescent(_font))/2+CTFontGetDescent(_font));
  for (int i=0;i<_cols;i++) [self reset:&_streams[i] initially:YES];
}
- (void)startAnimation {
  [super startAnimation];
  _lastTick=CACurrentMediaTime();
  _running=YES;
  self.needsDisplay=YES;
}
- (void)stopAnimation {
  _running=NO;
  [super stopAnimation];
}
- (void)animateOneFrame {
  if (!_running) return;
  [self layoutRain];
  CFTimeInterval t=CACurrentMediaTime();
  double dt=fmin(.085,fmax(.001,t-_lastTick));
  _lastTick=t;
  for (int i=0;i<_cols;i++) {
    Stream *s=&_streams[i];
    if (s->pause>0) { s->pause-=dt; continue; }
    int before=(int)floorf(s->head);
    s->head+=s->speed*dt;
    int after=(int)floorf(s->head);
    for (int row=before+1;row<=after;row++) {
      int k=(row%MaxTail+MaxTail)%MaxTail;
      s->glyph[k]=advance(&_seed)%Symbols;
    }
    if ((advance(&_seed)&7)==0 && after>=0 && after<_rows) {
      int age=advance(&_seed)%s->tail;
      int k=((after-age)%MaxTail+MaxTail)%MaxTail;
      s->glyph[k]=advance(&_seed)%Symbols;
    }
    if (s->head-s->tail>_rows) [self reset:s initially:NO];
  }
  self.needsDisplay=YES;
}
- (void)drawRect:(NSRect)dirty {
  (void)dirty;
  [self layoutRain];
  CGContextRef cg=NSGraphicsContext.currentContext.CGContext;
  if (!cg) return;
  CGRect b=NSRectToCGRect(self.bounds);
  CGContextSetRGBFillColor(cg,0,0.005,0.001,1);
  CGContextFillRect(cg,b);
  CGContextSetTextMatrix(cg,CGAffineTransformIdentity);
  CGContextSetTextDrawingMode(cg,kCGTextFill);
  int counts[Bands]={0};
  for (int col=0;col<_cols;col++) {
    const Stream *s=&_streams[col];
    if (s->pause>0) continue;
    int head=(int)floorf(s->head);
    for (int age=0;age<s->tail;age++) {
      int row=head-age;
      if (row<0 || row>=_rows) continue;
      int k=s->glyph[row%MaxTail];
      float f=1.f-(float)age/(float)s->tail;
      int band=age==0 ? Bands-1 : (int)fminf(Bands-2,1+(Bands-3)*s->weight*f*f);
      int at=counts[band]++;
      _bandGlyphs[band][at]=_glyphs[k];
      _bandPoints[band][at]=CGPointMake(b.origin.x+col*_stepX+(_stepX-_advances[k].width)/2,
        CGRectGetMaxY(b)-(row+1)*_stepY+_baseline);
    }
  }
  for (int band=1;band<Bands-1;band++) {
    if (!counts[band]) continue;
    CGFloat a=(CGFloat)band/(Bands-2);
    CGContextSetRGBFillColor(cg,.007+.12*a*a,.022+.86*a,.016+.27*a,1);
    CTFontDrawGlyphs(_font,_bandGlyphs[band],_bandPoints[band],counts[band],cg);
  }
  int tip=Bands-1;
  if (counts[tip]) {
    CGContextSaveGState(cg);
    CGColorRef halo=CGColorCreateGenericRGB(.05,1,.40,.62);
    CGContextSetShadowWithColor(cg,CGSizeZero,3.2,halo);
    CGColorRelease(halo);
    CGContextSetRGBFillColor(cg,.73,1,.85,1);
    CTFontDrawGlyphs(_font,_bandGlyphs[tip],_bandPoints[tip],counts[tip],cg);
    CGContextRestoreGState(cg);
  }
}
@end
