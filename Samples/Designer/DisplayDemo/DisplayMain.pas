unit DisplayMain;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Vcl.Graphics,
  WinUI.Forms, WinUI.Controls, WinUI.Inputs, WinUI.Display,
  WinUI.Media, WinUI.App;

type
  TfrmDisplay = class(TWinUIForm)
    pnlShapes: TWUIPanel;
    lblShapes: TWUILabel;
    shpRect: TWUIShape;
    shpRound: TWUIShape;
    shpCircle: TWUIShape;
    shpRing: TWUIShape;
    rtAbout: TWUIRichText;
    dsBirth: TWUIDateSpinner;
    lblDate: TWUILabel;
    mpPlayer: TWUIMediaPlayer;
    btnPlay: TWUIButton;
    btnPause: TWUIButton;
    lblMedia: TWUILabel;
    btnNotify: TWUIButton;
    lblNotif: TWUILabel;
    ntfDemo: TWUINotification;
    btnColor: TWUIButton;
    procedure dsBirthChange(Sender: TObject);
    procedure btnPlayClick(Sender: TObject);
    procedure btnPauseClick(Sender: TObject);
    procedure mpPlayerMediaOpened(Sender: TObject);
    procedure mpPlayerMediaEnded(Sender: TObject);
    procedure mpPlayerMediaFailed(Sender: TObject; const ErrorMessage: string);
    procedure btnNotifyClick(Sender: TObject);
    procedure ntfDemoActivated(Sender: TObject; ButtonIndex: Integer; const Argument: string);
    procedure btnColorClick(Sender: TObject);
  end;

var
  frmDisplay: TfrmDisplay;

implementation

{$R *.dfm}

procedure TfrmDisplay.dsBirthChange(Sender: TObject);
begin
  if dsBirth.IsEmpty then
    lblDate.Caption := 'Aucune date'
  else
    lblDate.Caption := 'Date choisie : ' + FormatDateTime('dddd d mmmm yyyy', dsBirth.Date);
end;

procedure TfrmDisplay.btnPlayClick(Sender: TObject);
begin
  mpPlayer.Play;
end;

procedure TfrmDisplay.btnPauseClick(Sender: TObject);
begin
  mpPlayer.Pause;
end;

procedure TfrmDisplay.mpPlayerMediaOpened(Sender: TObject);
begin
  lblMedia.Caption := Format('Média ouvert (%.1f s)', [mpPlayer.NaturalDuration]);
end;

procedure TfrmDisplay.mpPlayerMediaEnded(Sender: TObject);
begin
  lblMedia.Caption := 'Lecture terminée';
end;

procedure TfrmDisplay.mpPlayerMediaFailed(Sender: TObject; const ErrorMessage: string);
begin
  lblMedia.Caption := 'Erreur : ' + ErrorMessage;
end;

procedure TfrmDisplay.btnNotifyClick(Sender: TObject);
begin
  ntfDemo.Argument := 'commande=42';
  ntfDemo.Show('Commande prête', 'La commande n° 42 peut être retirée.');
  lblNotif.Caption := 'Notification envoyée';
end;

procedure TfrmDisplay.ntfDemoActivated(Sender: TObject; ButtonIndex: Integer; const Argument: string);
begin
  if ButtonIndex < 0 then
    lblNotif.Caption := 'Notification ouverte (' + Argument + ')'
  else
    lblNotif.Caption := 'Bouton « ' + ntfDemo.Buttons[ButtonIndex] + ' » (' + Argument + ')';
end;

procedure TfrmDisplay.btnColorClick(Sender: TObject);
begin
  if pnlShapes.Background = clDefault then
    pnlShapes.Background := $00F5E6D9
  else
    pnlShapes.Background := clDefault;
end;

end.
