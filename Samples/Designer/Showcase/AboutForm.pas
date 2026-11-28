unit AboutForm;

// Second window (TWinUIForm shown by Show), freed when it closes.

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Vcl.Forms,
  WinUI.Forms, WinUI.Controls, WinUI.Display;

type
  TfrmAbout = class(TWinUIForm)
    lblTitle: TWUILabel;
    lblVersion: TWUILabel;
    lblText: TWUILabel;
    lblOpened: TWUILabel;
    btnClose: TWUIButton;
    fiInfo: TWUIFontIcon;
    procedure FormCreate(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure btnCloseClick(Sender: TObject);
  end;

implementation

{$R *.dfm}

procedure TfrmAbout.FormCreate(Sender: TObject);
begin
  lblOpened.Caption := 'Opened at ' + FormatDateTime('hh:nn:ss', Now);
end;

procedure TfrmAbout.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  Action := caFree;
end;

procedure TfrmAbout.btnCloseClick(Sender: TObject);
begin
  Close;
end;

end.
