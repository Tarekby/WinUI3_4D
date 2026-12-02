unit TransferPage;

// Drag, drop and clipboard: native Windows data transfer (WinUI.DataTransfer). The drop
// zone accepts files from Explorer and text from any application; the purple card is a
// drag source; the clipboard line follows every copy, in any application.

interface

uses
  System.SysUtils, System.Math, System.StrUtils, Winapi.WinRT, System.Win.WinRT,
  Winapi.CommonTypes, Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Interop, WinUI.DataTransfer, WinUI.Xaml.Runtime, WinUI.Xaml.Controls;

type
  TTransferPage = class(TXamlPage)
  private
    DropZone: TXBorder;
    Dropped: TXTextBlock;
    DragMe: TXBorder;
    ClipText: TXTextBox;
    ClipInfo: TXTextBlock;
    FAlive: IWUIAlive;
    procedure ShowDropped(const AContent: TWUIDataContent);
    procedure ClipboardChanged;
  protected
    procedure Loaded; override;
  public
    destructor Destroy; override;
  published
    procedure Copy_Click;
    procedure Paste_Click;
  end;

implementation

{$R *.xaml.res}

procedure TTransferPage.Loaded;
begin
  // the page can be freed (not cached): handlers abandoned after that
  FAlive := WUINewAlive;
  WUIEnableDrop(DropZone,
    procedure(C: TWUIDataContent)
    begin
      ShowDropped(C);
    end, 'Drop into WinUI for Delphi', FAlive);
  WUIEnableDrag(DragMe,
    function: string
    begin
      Result := 'Hello from WinUI for Delphi!';
    end, FAlive);
  WUIWatchClipboard(ClipboardChanged);
  ClipboardChanged;
end;

destructor TTransferPage.Destroy;
begin
  WUIWatchClipboard(nil);
  if FAlive <> nil then
    FAlive.Kill;
  inherited;
end;

procedure TTransferPage.ShowDropped(const AContent: TWUIDataContent);
var
  Names: string;
begin
  if AContent.HasFiles then
  begin
    Names := '';
    for var I := 0 to Min(Length(AContent.Files), 5) - 1 do
      Names := Names + IfThen(Names <> '', ', ', '') + ExtractFileName(AContent.Files[I]);
    if Length(AContent.Files) > 5 then
      Names := Names + ', ...';
    Dropped.Text := Format('%d file(s) dropped: %s', [Length(AContent.Files), Names]);
  end
  else
    Dropped.Text := 'Text dropped: "' + AContent.Text + '"';
end;

procedure TTransferPage.Copy_Click;
begin
  WUIClipboardSetText(ClipText.Text);
end;

procedure TTransferPage.Paste_Click;
begin
  var C := WUIClipboardContent;
  if C.HasFiles then
    ClipText.Text := Format('%d file(s): %s', [Length(C.Files), C.Files[0]])
  else
    ClipText.Text := C.Text;
end;

procedure TTransferPage.ClipboardChanged;
begin
  var C := WUIClipboardContent;
  if C.HasFiles then
    ClipInfo.Text := Format('Clipboard now holds %d file(s), copied in Explorer.', [Length(C.Files)])
  else if C.HasText then
    ClipInfo.Text := 'Clipboard now holds: "' + Copy(C.Text, 1, 120) + '"'
  else
    ClipInfo.Text := 'Clipboard: nothing this page can read (an image, perhaps).';
end;

initialization
  XamlRegisterPage(TTransferPage);
end.
