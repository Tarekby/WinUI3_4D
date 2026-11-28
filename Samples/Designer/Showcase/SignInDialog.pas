unit SignInDialog;

// Sign in: a second dialog designed as a form (TWinUIDialog).

interface

uses
  System.SysUtils, System.Classes, System.UITypes, Vcl.Controls,
  WinUI.Forms, WinUI.Controls;

type
  TfrmSignIn = class(TWinUIDialog)
    edtUser: TWUIEdit;
    pwdPassword: TWUIPasswordEdit;
    chkRemember: TWUICheckBox;
  public
    /// True if the user signed in; AName: the user name typed
    class function Execute(out AName: string): Boolean;
  end;

implementation

{$R *.dfm}

class function TfrmSignIn.Execute(out AName: string): Boolean;
begin
  var D := TfrmSignIn.Create(nil);
  try
    Result := D.ShowModal = mrOk;
    AName := D.edtUser.Text.Trim;
    if AName = '' then
      AName := '(no name)';
  finally
    D.Free;
  end;
end;

end.
