unit MainForm;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.Navigation, WinUI.Pages;

type
  TfrmMain = class(TWinUIForm)
    nav: TWUINavigationView;
    fraMain: TWUIFrame;
  end;

var
  frmMain: TfrmMain;

implementation

{$R *.dfm}

end.
