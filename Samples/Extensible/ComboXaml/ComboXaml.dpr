program ComboXaml;

// Extensions WinUI for Delphi (Source\Extensible) en XAML : ComboBox natif avec
// wui:ComboBox.ClearButton, et balise <wui:MultiComboBox> (sélection multiple en puces).

{$R 'ComboWindow.res' 'ComboWindow.rc'}

uses
  WinUI.Xaml.Runtime,
  WinUI.Ext.XamlCombos,
  ComboWindow in 'ComboWindow.pas';

begin
  TXamlApplication.Run(TComboWindow);
end.
