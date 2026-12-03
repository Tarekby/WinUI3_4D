{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

program XamlLint;

// Vérifie des fichiers .xaml et leur code-behind (WinUI.Xaml.Lint), hors de l'IDE :
//   XamlLint <fichier.xaml | dossier>... [--no-warnings]
// Un dossier est parcouru récursivement (dossiers de sortie Win32/Win64 exclus). Pour
// chaque .xaml : le .pas voisin est son code-behind ; les .pas et .xaml du même dossier
// sont les autres sources (modèles de vue, ressources). Une ligne par problème, au
// format des compilateurs (fichier(ligne,colonne): error WUI102: …).
// Code de sortie : 0 sans erreur, 1 si une erreur, 2 si un fichier est illisible.

{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Generics.Collections,
  WinUI.Xaml.Lang in '..\..\Source\Core\WinUI.Xaml.Lang.pas',
  WinUI.Xaml.Loader in '..\..\Source\Xaml\WinUI.Xaml.Loader.pas',
  WinUI.Xaml.CodeGen in '..\..\Source\Xaml\WinUI.Xaml.CodeGen.pas',
  WinUI.Xaml.Lint in '..\..\Source\Xaml\WinUI.Xaml.Lint.pas';

var
  Errors, Warnings: Integer;
  NoWarnings: Boolean;
  Files: TList<string>;

procedure Collect(const APath: string);
begin
  if TDirectory.Exists(APath) then
  begin
    for var F in TDirectory.GetFiles(APath, '*.xaml', TSearchOption.soAllDirectories) do
      if not F.Contains('\Win32\') and not F.Contains('\Win64\') and not F.Contains('\__history\') then
        Files.Add(F);
  end
  else if TFile.Exists(APath) then
    Files.Add(TPath.GetFullPath(APath))
  else
  begin
    Writeln(ErrOutput, APath, ': not found');
    ExitCode := 2;
  end;
end;

procedure LintFile(const AFile: string);
begin
  var Xaml := XamlReadTextFile(AFile);
  var PasFile := ChangeFileExt(AFile, '.pas');
  var Pas := '';
  if TFile.Exists(PasFile) then
    Pas := XamlReadTextFile(PasFile);
  // autres sources du dossier : modèles de vue (.pas), ressources (.xaml)
  for var D in XamlDiagnostics(Xaml, Pas, AFile, XamlLintSources(AFile)) do
  begin
    if D.IsError then
      Inc(Errors)
    else
    begin
      Inc(Warnings);
      if NoWarnings then
        Continue;
    end;
    Writeln(XamlLintText(AFile, D));
  end;
end;

begin
  Files := TList<string>.Create;
  try
    try
      for var I := 1 to ParamCount do
        if SameText(ParamStr(I), '--no-warnings') then
          NoWarnings := True
        else
          Collect(ParamStr(I));
      if Files.Count = 0 then
      begin
        Writeln('XamlLint <file.xaml | folder>... [--no-warnings]');
        Halt(2);
      end;
      for var F in Files do
        try
          LintFile(F);
        except
          on E: Exception do
          begin
            Writeln(ErrOutput, F, ': ', E.Message);
            ExitCode := 2;
          end;
        end;
      Writeln(Format('%d file(s), %d error(s), %d warning(s)', [Files.Count, Errors, Warnings]));
      if (Errors > 0) and (ExitCode = 0) then
        ExitCode := 1;
    except
      on E: Exception do
      begin
        Writeln(ErrOutput, E.ClassName, ': ', E.Message);
        ExitCode := 2;
      end;
    end;
  finally
    Files.Free;
  end;
end.
