unit MotionPage;

// Motion: native WinUI animations. The XAML declares the transitions (OpacityTransition,
// ThemeShadow, EntranceThemeTransition, a Storyboard); the code only sets new values
// (WinUI.Motion) and WinUI's composition engine animates.

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop, WinUI.Motion, WinUI.Xaml.Runtime, WinUI.Xaml.Controls, Winapi.Microsoft.UI.Xaml.Media;

type
  TMotionPage = class(TXamlPage)
  private
    HeartScale: IScaleTransform;
    Target: TXBorder;
    Lifted: TXBorder;
    LiftedText: TXTextBlock;
    Depth: TXSlider;
    Thumb: TXBorder;
    Detail: TXBorder;
    FSlid, FGrown: Boolean;
    FAngle: Single;
  published
    procedure Fade_Click;
    procedure Slide_Click;
    procedure Grow_Click;
    procedure Spin_Click;
    procedure Reset_Click;
    procedure Depth_ValueChanged;
    procedure Pulse_Click;
    procedure Open_Click;
    procedure Close_Click;
    procedure Drill_Click;
    procedure SlideNav_Click;
  end;

implementation

{$R *.xaml.res}

uses
  HomePage, CustomersPage;

// Target has the four implicit transitions in XAML: each new value is animated
procedure TMotionPage.Fade_Click;
begin
  if Target.Opacity < 1 then
    Target.Opacity := 1
  else
    Target.Opacity := 0.25;
end;

procedure TMotionPage.Slide_Click;
begin
  FSlid := not FSlid;
  if FSlid then
    WUITranslate(Target, 250, 0)
  else
    WUITranslate(Target, 0, 0);
end;

procedure TMotionPage.Grow_Click;
begin
  FGrown := not FGrown;
  if FGrown then
    WUISetZoom(Target, 1.3)
  else
    WUISetZoom(Target, 1);
end;

procedure TMotionPage.Spin_Click;
begin
  FAngle := FAngle + 90;
  WUISetRotation(Target, FAngle);
end;

procedure TMotionPage.Reset_Click;
begin
  FSlid := False;
  FGrown := False;
  FAngle := 0;
  Target.Opacity := 1;
  WUITranslate(Target, 0, 0);
  WUISetZoom(Target, 1);
  WUISetRotation(Target, 0);
  // and the heart of the Pulse storyboard: pulse stopped, original size
  Storyboard('Pulse').Stop;
  HeartScale.ScaleX := 1;
  HeartScale.ScaleY := 1;
end;

// ThemeShadow: the depth follows the slider, animated by TranslationTransition
procedure TMotionPage.Depth_ValueChanged;
begin
  if (Lifted = nil) or (LiftedText = nil) then
    Exit;   // first ValueChanged, while the XAML loads
  WUISetElevation(Lifted, Depth.Value);
  LiftedText.Text := Format('Elevation %.0f', [Depth.Value]);
end;

// Storyboard x:Key="Pulse" of the page resources
procedure TMotionPage.Pulse_Click;
begin
  Storyboard('Pulse').&Begin;
end;

// Connected animation: the thumbnail seems to grow into the detail view...
procedure TMotionPage.Open_Click;
begin
  WUIConnectedPrepare('photo', Thumb);
  Detail.Visibility := Winapi.Microsoft.CommonTypes.Visibility.Visible;
  WUIConnectedStart('photo', Detail);
end;

// ...and to shrink back into the thumbnail
procedure TMotionPage.Close_Click;
begin
  WUIConnectedPrepare('photo', Detail);
  Detail.Visibility := Winapi.Microsoft.CommonTypes.Visibility.Collapsed;
  WUIConnectedStart('photo', Thumb);
end;

// Native navigation transitions of the Frame
procedure TMotionPage.Drill_Click;
begin
  XamlNavigate(Frame, TCustomersPage, nil, ntDrillIn);
end;

procedure TMotionPage.SlideNav_Click;
begin
  XamlNavigate(Frame, THomePage, nil, ntSlideFromRight);
end;

initialization
  XamlRegisterPage(TMotionPage);
end.
