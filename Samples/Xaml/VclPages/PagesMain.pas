unit PagesMain;

// VCL form: a VCL toolbar, a TWUIHost that shows the XAML page PeoplePage
// (XamlPage property, set in the Object Inspector) and a VCL status bar.

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Actions, Vcl.Graphics, Vcl.Controls,
  Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.ComCtrls, Vcl.ActnList, WinUI.Host;

type
  TfrmPages = class(TForm)
    pnlTools: TPanel;
    lblVcl: TLabel;
    edtName: TEdit;
    btnAdd: TButton;
    btnBack: TButton;
    WUIHost1: TWUIHost;
    StatusBar: TStatusBar;
    ActionList: TActionList;
    actAdd: TAction;
    actBack: TAction;
    procedure FormCreate(Sender: TObject);
    procedure actAddExecute(Sender: TObject);
    procedure actAddUpdate(Sender: TObject);
    procedure actBackExecute(Sender: TObject);
    procedure actBackUpdate(Sender: TObject);
  end;

var
  frmPages: TfrmPages;

implementation

{$R *.dfm}

uses
  WinUI.Xaml.Runtime, WinUI.Xaml.VclHost, PeoplePage;

procedure TfrmPages.FormCreate(Sender: TObject);
begin
  // XAML -> VCL: the page reports the clicked name
  TPeoplePage.OnPersonClick :=
    procedure(AName: string)
    begin
      StatusBar.SimpleText := Format('XAML page -> VCL: %s clicked', [AName]);
    end;
end;

// VCL -> XAML: the name typed in the VCL edit goes to the list of the XAML page
procedure TfrmPages.actAddExecute(Sender: TObject);
begin
  if not (WUIHost1.CurrentPage is TPeoplePage) then
    WUIHost1.GoBack;   // back to the list (cached page: NavigationCacheMode="Required")
  if WUIHost1.CurrentPage is TPeoplePage then
  begin
    TPeoplePage(WUIHost1.CurrentPage).AddPerson(Trim(edtName.Text));
    StatusBar.SimpleText := Format('VCL -> XAML page: %s added', [Trim(edtName.Text)]);
    edtName.Clear;
  end;
  edtName.SetFocus;
end;

procedure TfrmPages.actAddUpdate(Sender: TObject);
begin
  actAdd.Enabled := Trim(edtName.Text) <> '';
end;

// The VCL button drives the native back stack of the WinUI Frame
procedure TfrmPages.actBackExecute(Sender: TObject);
begin
  WUIHost1.GoBack;
end;

procedure TfrmPages.actBackUpdate(Sender: TObject);
begin
  actBack.Enabled := WUIHost1.CanGoBack;
end;

end.
