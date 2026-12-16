unit StyleMain;

// Démo de TWUIStyleManager (WinUI.StyleManager), comme TStyleManager en VCL et FMX :
// - à gauche, le style de l'application (Fluent, Slate, Sand, puis les fichiers du
//   dossier Styles : Nord, Forêt, Lavande, Corail, Graphite, Abysse, Sakura, Ambre,
//   Ocean, Rose, et les skins de WinUI Skin Designer : Aqua, Brutal, Candy, Classic,
//   Corporate, Flat, Forest, Mini, Neon, Outline, Paper, Pill, Sunset, Terminal), le
//   thème, et un bouton pour charger un autre .xaml. Une skin change aussi les tailles
//   et les modèles des contrôles : ici, fenêtre ouverte, seules ses couleurs suivent
//   (tailles et modèles sont lus à la création des contrôles ; la Gallery, elle, les
//   recrée) ;
// - au centre, des contrôles WinUI natifs : ils changent de couleurs fenêtre ouverte,
//   sans être recréés (survol, appui et focus restent ceux de WinUI) ;
// - à droite, le générateur : quelques graines (accent, teinte des neutres et son
//   intensité, profondeur des fonds en clair, arrondi, police) donnent un style complet « Perso », appliqué à chaque
//   réglage, avec ses contrastes vérifiés ; il s'enregistre en .xaml.

interface

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Diagnostics, Vcl.Controls,
  Vcl.Graphics, WinUI.Forms, WinUI.Controls, WinUI.Extras, WinUI.Inputs, WinUI.Advanced,
  WinUI.Pickers, WinUI.Interop, WinUI.StyleManager, WinUI.App;

type
  TfrmStyles = class(TWinUIForm)
    pnlSide: TWUIPanel;
    lblStyles: TWUILabel;
    cbStyle: TWUIComboBox;
    rbTheme: TWUIRadioButtons;
    btnLoad: TWUIButton;
    lblInfo: TWUILabel;
    cbScope: TWUIComboBox;
    pnlSample: TWUIPanel;
    lblSample: TWUILabel;
    btnNormal: TWUIButton;
    btnAccent: TWUIButton;
    btnDisabled: TWUIButton;
    edName: TWUIEdit;
    cbCity: TWUIComboBox;
    chkOption: TWUICheckBox;
    tsWifi: TWUIToggleSwitch;
    sldVolume: TWUISlider;
    pbLoad: TWUIProgressBar;
    lstItems: TWUIListBox;
    ibInfo: TWUIInfoBar;
    ibWarning: TWUIInfoBar;
    pnlGen: TWUIPanel;
    pnlGenBody: TWUIPanel;
    pnlGenFooter: TWUIPanel;
    lblGen: TWUILabel;
    rbColor: TWUIRadioButtons;
    cpColor: TWUIColorPicker;
    sldTint: TWUISlider;
    sldDepth: TWUISlider;
    nbRadius: TWUINumberBox;
    cbFont: TWUIComboBox;
    chkTintText: TWUICheckBox;
    ibContrast: TWUIInfoBar;
    btnSave: TWUIButton;
    odStyle: TWUIFileOpenPicker;
    sdStyle: TWUIFileSavePicker;
    procedure FormCreate(Sender: TObject);
    procedure cbStyleChange(Sender: TObject);
    procedure rbThemeChange(Sender: TObject);
    procedure btnLoadClick(Sender: TObject);
    procedure rbColorChange(Sender: TObject);
    procedure cpColorChange(Sender: TObject);
    procedure SeedChange(Sender: TObject);
    procedure btnSaveClick(Sender: TObject);
    procedure cbScopeChange(Sender: TObject);
  private
    FFilling: Boolean;
    FAccent: Cardinal;          // $RRGGBB
    FTint: Cardinal;
    FGenerating: Boolean;       // génération demandée (une seule par tour de boucle)
    FAlive: IWUIAlive;
    procedure FillStyles;
    procedure LoadStyleFolder;
    procedure ApplyStyle(const AName: string);
    function CurrentSeed: TWUIStyleSeed;
    procedure GenerateLater;
    procedure GenerateNow;
  public
    destructor Destroy; override;
  end;

var
  frmStyles: TfrmStyles;

implementation

uses
  System.Math;

{$R *.dfm}

const
  GENERATED_NAME = 'Perso';

// TColor (BGR) <-> $RRGGBB
function ColorToRgb(C: TColor): Cardinal;
begin
  Result := (Cardinal(C and $FF) shl 16) or Cardinal(C and $FF00) or Cardinal((C shr 16) and $FF);
end;

function RgbToColor(V: Cardinal): TColor;
begin
  Result := TColor(((V and $FF) shl 16) or (V and $FF00) or ((V shr 16) and $FF));
end;

procedure TfrmStyles.FormCreate(Sender: TObject);
begin
  FAlive := WUINewAlive;
  FAccent := $0F6CBD;
  FTint := $3D6F99;
  FFilling := True;
  cpColor.Color := RgbToColor(FAccent);
  FFilling := False;
  LoadStyleFolder;
  FillStyles;
  lblInfo.Caption := 'Choisissez un style : la fen'#234'tre change sans '#234'tre recr'#233'e.';
end;

destructor TfrmStyles.Destroy;
begin
  if FAlive <> nil then
    FAlive.Kill;   // génération différée abandonnée
  inherited;
end;

// Styles .xaml du dossier Styles de la démo (l'exe est dans Win32 ou Win64)
procedure TfrmStyles.LoadStyleFolder;
begin
  var Dir := TPath.Combine(ExtractFilePath(ParamStr(0)), '..\Styles');
  if not TDirectory.Exists(Dir) then
    Dir := TPath.Combine(ExtractFilePath(ParamStr(0)), 'Styles');
  if not TDirectory.Exists(Dir) then
    Exit;
  for var F in TDirectory.GetFiles(Dir, '*.xaml') do
    try
      TWUIStyleManager.LoadFromFile(F);
    except
      on E: Exception do
        WUIShowException(E);
    end;
end;

// Liste des styles, style actif coché
procedure TfrmStyles.FillStyles;
begin
  FFilling := True;
  try
    var Names := TWUIStyleManager.StyleNames;
    cbStyle.Items.BeginUpdate;
    try
      cbStyle.Items.Clear;
      for var N in Names do
        cbStyle.Items.Add(N);
    finally
      cbStyle.Items.EndUpdate;
    end;
    cbStyle.ItemIndex := cbStyle.Items.IndexOf(TWUIStyleManager.ActiveStyleName);
    // style de portée du panneau Aperçu : '' = celui de l'application
    cbScope.Items.BeginUpdate;
    try
      cbScope.Items.Clear;
      cbScope.Items.Add('(celui de l''application)');
      for var N in Names do
        cbScope.Items.Add(N);
    finally
      cbScope.Items.EndUpdate;
    end;
    cbScope.ItemIndex := Max(0, cbScope.Items.IndexOf(pnlSample.WinUIStyleName));
  finally
    FFilling := False;
  end;
end;

procedure TfrmStyles.cbScopeChange(Sender: TObject);
begin
  if FFilling or (cbScope.ItemIndex < 0) then
    Exit;
  if cbScope.ItemIndex = 0 then
    pnlSample.WinUIStyleName := ''
  else
    pnlSample.WinUIStyleName := cbScope.Items[cbScope.ItemIndex];
end;

procedure TfrmStyles.ApplyStyle(const AName: string);
begin
  var SW := TStopwatch.StartNew;
  if TWUIStyleManager.TrySetStyle(AName) then
    lblInfo.Caption := Format('Style « %s » appliqu'#233' en %d ms.', [AName, SW.ElapsedMilliseconds])
  else
    FillStyles;   // style refusé : le précédent reste coché
end;

procedure TfrmStyles.cbStyleChange(Sender: TObject);
begin
  // remplissage, ou sélection rendue par la liste native après son chargement
  if FFilling or (cbStyle.ItemIndex < 0) or
     SameText(cbStyle.Items[cbStyle.ItemIndex], TWUIStyleManager.ActiveStyleName) then
    Exit;
  ApplyStyle(cbStyle.Items[cbStyle.ItemIndex]);
end;

procedure TfrmStyles.rbThemeChange(Sender: TObject);
const
  Themes: array[0..2] of TWUITheme = (wtDefault, wtLight, wtDark);
begin
  if rbTheme.ItemIndex >= 0 then
    Theme := Themes[rbTheme.ItemIndex];
end;

// Un autre style .xaml : enregistré, puis appliqué
procedure TfrmStyles.btnLoadClick(Sender: TObject);
var
  Name: string;
begin
  if not odStyle.PickSingleFile then
    Exit;
  try
    Name := TWUIStyleManager.LoadFromFile(odStyle.Path);
  except
    on E: Exception do
    begin
      WUIShowException(E);
      Exit;
    end;
  end;
  FillStyles;
  ApplyStyle(Name);
  FillStyles;
end;

{ Générateur }

function TfrmStyles.CurrentSeed: TWUIStyleSeed;
begin
  Result := TWUIStyleSeed.Create(GENERATED_NAME);
  Result.Accent := FAccent;
  Result.Tint := FTint;
  Result.TintStrength := sldTint.Position / 100;
  Result.TintDepth := sldDepth.Position / 100;
  Result.TintText := chkTintText.Checked;
  Result.CornerRadius := Round(nbRadius.Value);
  if cbFont.ItemIndex > 0 then
    Result.FontFamily := cbFont.Items[cbFont.ItemIndex];
end;

// Couleur modifiée par le sélecteur : accent ou teinte
procedure TfrmStyles.rbColorChange(Sender: TObject);
begin
  FFilling := True;
  try
    if rbColor.ItemIndex = 1 then
      cpColor.Color := RgbToColor(FTint)
    else
      cpColor.Color := RgbToColor(FAccent);
  finally
    FFilling := False;
  end;
end;

procedure TfrmStyles.cpColorChange(Sender: TObject);
begin
  if FFilling then
    Exit;
  if rbColor.ItemIndex = 1 then
    FTint := ColorToRgb(cpColor.Color)
  else
    FAccent := ColorToRgb(cpColor.Color);
  GenerateLater;
end;

procedure TfrmStyles.SeedChange(Sender: TObject);
begin
  if not FFilling then
    GenerateLater;
end;

// Un glissement du sélecteur ou du curseur envoie des dizaines de changements : une
// seule génération par tour de boucle
procedure TfrmStyles.GenerateLater;
begin
  if FGenerating then
    Exit;
  FGenerating := True;
  WUIRunLater(GenerateNow, FAlive);
end;

procedure TfrmStyles.GenerateNow;
begin
  FGenerating := False;
  var Seed := CurrentSeed;
  TWUIStyleManager.Generate(Seed);
  FillStyles;
  ApplyStyle(GENERATED_NAME);
  FillStyles;
  var W := TWUIStyleManager.ContrastWarnings(Seed);
  ibContrast.Visible := Length(W) > 0;
  if Length(W) > 0 then
    ibContrast.Message := string.Join(#13#10, W);
end;

procedure TfrmStyles.btnSaveClick(Sender: TObject);
begin
  sdStyle.SuggestedFileName := GENERATED_NAME;
  if not sdStyle.PickSaveFile then
    Exit;
  TFile.WriteAllText(sdStyle.Path, TWUIStyleManager.GenerateXaml(CurrentSeed), TEncoding.UTF8);
  lblInfo.Caption := 'Style enregistr'#233' : ' + sdStyle.Path;
end;

end.
