unit InputsMain;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.MenuEntries, WinUI.Inputs, WinUI.App;

type
  TfrmInputs = class(TWinUIForm)
    lblTitle: TWUILabel;
    tpMeeting: TWUITimePicker;
    tbBold: TWUIToggleButton;
    ddExport: TWUIDropDownButton;
    sbSave: TWUISplitButton;
    rtNote: TWUIRating;
    asbCity: TWUIAutoSuggestBox;
    lblLog: TWUILabel;
    cmExport: TWUIContextMenu;
    cmSave: TWUIContextMenu;
    procedure tpMeetingChange(Sender: TObject);
    procedure tbBoldClick(Sender: TObject);
    procedure ExportClick(Sender: TObject);
    procedure sbSaveClick(Sender: TObject);
    procedure cmSaveItems0Click(Sender: TObject);
    procedure rtNoteChange(Sender: TObject);
    procedure asbCitySubmit(Sender: TObject; const AText: string);
    procedure asbCitySuggestionChosen(Sender: TObject; const AText: string);
  private
    procedure Log(const S: string);
  end;

var
  frmInputs: TfrmInputs;

implementation

{$R *.dfm}

procedure TfrmInputs.Log(const S: string);
begin
  lblLog.Caption := S;
end;

procedure TfrmInputs.tpMeetingChange(Sender: TObject);
begin
  if tpMeeting.IsEmpty then
    Log('Heure : aucune')
  else
    Log('Heure du rendez-vous : ' + FormatDateTime('hh:nn', tpMeeting.Time));
end;

procedure TfrmInputs.tbBoldClick(Sender: TObject);
begin
  if tbBold.Checked then
    Log('Gras : activé')
  else
    Log('Gras : désactivé');
end;

// Éléments du menu « Exporter » (DropDownButton)
procedure TfrmInputs.ExportClick(Sender: TObject);
begin
  Log('Export : ' + (Sender as TWUIMenuEntry).Caption);
end;

// Action principale du SplitButton
procedure TfrmInputs.sbSaveClick(Sender: TObject);
begin
  Log('Enregistré');
end;

procedure TfrmInputs.cmSaveItems0Click(Sender: TObject);
begin
  Log('Enregistrer sous…');
end;

procedure TfrmInputs.rtNoteChange(Sender: TObject);
begin
  if rtNote.Value < 0 then
    Log('Note effacée')
  else
    Log(Format('Note : %g / %d', [rtNote.Value, rtNote.MaxRating]));
end;

procedure TfrmInputs.asbCitySubmit(Sender: TObject; const AText: string);
begin
  Log('Recherche : ' + AText);
end;

procedure TfrmInputs.asbCitySuggestionChosen(Sender: TObject; const AText: string);
begin
  Log('Ville choisie : ' + AText);
end;

end.
