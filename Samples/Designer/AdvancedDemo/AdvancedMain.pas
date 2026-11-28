unit AdvancedMain;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Vcl.Graphics,
  WinUI.Forms, WinUI.Controls, WinUI.Advanced, WinUI.WebView, WinUI.App;

type
  TfrmAdvanced = class(TWinUIForm)
    lblTitle: TWUILabel;
    cpColor: TWUIColorPicker;
    pnlSwatch: TWUIPanel;
    lblSwatch: TWUILabel;
    cvDate: TWUICalendarView;
    sbView: TWUISelectorBar;
    reNotes: TWUIRichEdit;
    btnBold: TWUIButton;
    btnItalic: TWUIButton;
    btnUnderline: TWUIButton;
    btnHelp: TWUIButton;
    wvPage: TWUIWebView;
    lblLog: TWUILabel;
    ttHelp: TWUITeachingTip;
    procedure cpColorChange(Sender: TObject);
    procedure cvDateChange(Sender: TObject);
    procedure sbViewChange(Sender: TObject);
    procedure btnBoldClick(Sender: TObject);
    procedure btnItalicClick(Sender: TObject);
    procedure btnUnderlineClick(Sender: TObject);
    procedure btnHelpClick(Sender: TObject);
    procedure ttHelpActionClick(Sender: TObject);
    procedure wvPageNavigationCompleted(Sender: TObject; Success: Boolean);
    procedure reNotesChange(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    procedure Log(const S: string);
  end;

var
  frmAdvanced: TfrmAdvanced;

implementation

{$R *.dfm}

const
  Pages: array[0..2] of string = (
    '<html><body style="font-family:Segoe UI;margin:24px"><h2>Accueil</h2>' +
      '<p>Page HTML affichée par <b>NavigateToString</b> dans un WebView2.</p></body></html>',
    'https://learn.microsoft.com/windows/apps/winui/winui3/',
    'https://www.embarcadero.com/products/delphi');

procedure TfrmAdvanced.Log(const S: string);
begin
  lblLog.Caption := S;
end;

// la fenêtre est affichée : la page d'accueil peut être chargée
procedure TfrmAdvanced.FormShow(Sender: TObject);
begin
  wvPage.NavigateToString(Pages[0]);
end;

procedure TfrmAdvanced.cpColorChange(Sender: TObject);
begin
  lblSwatch.Caption := Format('Couleur : #%.6x', [ColorToRGB(cpColor.Color)]);
  Log('Couleur choisie');
end;

procedure TfrmAdvanced.cvDateChange(Sender: TObject);
begin
  if cvDate.Date = 0 then
    Log('Aucune date')
  else
    Log('Date : ' + FormatDateTime('dddd d mmmm yyyy', cvDate.Date));
end;

procedure TfrmAdvanced.sbViewChange(Sender: TObject);
begin
  if sbView.ItemIndex = 0 then
    wvPage.NavigateToString(Pages[0])
  else if sbView.ItemIndex > 0 then
    wvPage.Navigate(Pages[sbView.ItemIndex]);
end;

procedure TfrmAdvanced.btnBoldClick(Sender: TObject);
begin
  reNotes.ToggleBold;
end;

procedure TfrmAdvanced.btnItalicClick(Sender: TObject);
begin
  reNotes.ToggleItalic;
end;

procedure TfrmAdvanced.btnUnderlineClick(Sender: TObject);
begin
  reNotes.ToggleUnderline;
end;

procedure TfrmAdvanced.btnHelpClick(Sender: TObject);
begin
  ttHelp.Show;
end;

procedure TfrmAdvanced.ttHelpActionClick(Sender: TObject);
begin
  cpColor.Color := clTeal;
  ttHelp.Hide;
  Log('Couleur réinitialisée depuis la bulle d''aide');
end;

procedure TfrmAdvanced.wvPageNavigationCompleted(Sender: TObject; Success: Boolean);
begin
  if Success and (wvPage.URL = 'about:blank') then
    Log('Page HTML affichée')
  else if Success then
    Log('Page chargée : ' + wvPage.URL)
  else
    Log('Échec du chargement : ' + wvPage.URL);
end;

procedure TfrmAdvanced.reNotesChange(Sender: TObject);
begin
  Log(Format('Notes : %d caractères', [Length(reNotes.Text)]));
end;

end.