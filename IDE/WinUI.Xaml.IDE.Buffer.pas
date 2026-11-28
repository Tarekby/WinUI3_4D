{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.IDE.Buffer;

// Lecture et écriture des tampons d'édition de RAD Studio, en un seul endroit : le
// tampon est en UTF-8 et ses positions en octets ; une écriture est une modification
// annulable (Ctrl+Z) ; les fins de ligne écrites sont celles du tampon ; un découpage
// ne coupe jamais une paire de substitution (emoji) ; un tampon en lecture seule ou
// une erreur de l'IDE ne lève pas d'exception dans les rappels de l'IDE.

interface

uses
  System.SysUtils, ToolsAPI, WinUI.Xaml.CodeGen;

/// Octets UTF-8 complets d'un tampon (modifications non enregistrées comprises) :
/// les positions de l'IDE (CharPosToPos) sont des index dans ce tableau
function XamlReaderBytes(const AReader: IOTAEditReader): TBytes;

/// Texte complet d'un tampon (modifications non enregistrées comprises)
function XamlReaderText(const AReader: IOTAEditReader): string;

/// Éditeur de source du fichier ouvert dans l'IDE ; AOpen : l'ouvre s'il ne l'est pas
/// (sans le montrer) ; nil si impossible
function XamlFindSourceEditor(const AFileName: string; AOpen: Boolean = False): IOTASourceEditor;

/// Texte d'un fichier : tampon de l'éditeur s'il est ouvert, sinon le disque (BOM, sinon UTF-8)
function XamlBufferText(const AFileName: string): string;

/// Remplacements AEdits (positions croissantes dans AOld, le texte actuel du tampon) en
/// une seule modification annulable ; False en cas d'échec (noté dans la vue Messages)
function XamlApplyEdits(const AEditor: IOTASourceEditor; const AOld: string;
  const AEdits: TArray<TXamlTextEdit>): Boolean;

/// Le tampon reçoit le texte ANew : seule la partie qui diffère est réécrite, avec les
/// fins de ligne du tampon ; False en cas d'échec ou si rien ne change
function XamlReplaceText(const AEditor: IOTASourceEditor; const ANew: string): Boolean;

implementation

uses
  System.Classes, System.IOUtils, System.Character, WinUI.Xaml.Loader, WinUI.Xaml.Lang, WinUI.Xaml.IDE;

function XamlReaderBytes(const AReader: IOTAEditReader): TBytes;
const
  Chunk = 64 * 1024;
var
  Pos, Read: Integer;
begin
  Pos := 0;
  repeat
    SetLength(Result, Pos + Chunk);
    Read := AReader.GetText(Pos, PAnsiChar(@Result[Pos]), Chunk);
    Inc(Pos, Read);
  until Read < Chunk;
  SetLength(Result, Pos);
end;

function XamlReaderText(const AReader: IOTAEditReader): string;
begin
  Result := TEncoding.UTF8.GetString(XamlReaderBytes(AReader));
end;

function XamlFindSourceEditor(const AFileName: string; AOpen: Boolean): IOTASourceEditor;

  function Find: IOTASourceEditor;
  begin
    Result := nil;
    var Module := (BorlandIDEServices as IOTAModuleServices).FindModule(AFileName);
    if Module = nil then
      Exit;
    for var I := 0 to Module.ModuleFileCount - 1 do
      if Supports(Module.ModuleFileEditors[I], IOTASourceEditor, Result) and
        SameText(Result.FileName, AFileName) then
        Exit;
    Result := nil;
  end;

begin
  Result := Find;
  if (Result = nil) and AOpen and TFile.Exists(AFileName) then
  begin
    (BorlandIDEServices as IOTAModuleServices).OpenModule(AFileName);
    Result := Find;
  end;
end;

function XamlBufferText(const AFileName: string): string;
begin
  var Editor := XamlFindSourceEditor(AFileName);
  if Editor <> nil then
    Exit(XamlReaderText(Editor.CreateReader));
  // disque : encodage du BOM, sinon UTF-8 (celui des .xaml et des unités récentes)
  var Bytes := TFile.ReadAllBytes(AFileName);
  var Enc: TEncoding := nil;
  var BomLen := TEncoding.GetBufferEncoding(Bytes, Enc);
  if BomLen = 0 then
    Enc := TEncoding.UTF8;
  Result := Enc.GetString(Bytes, BomLen, Length(Bytes) - BomLen);
end;

function ByteCount(const S: string; ACount: Integer): Integer;
begin
  Result := TEncoding.UTF8.GetByteCount(Copy(S, 1, ACount));
end;

function XamlApplyEdits(const AEditor: IOTASourceEditor; const AOld: string;
  const AEdits: TArray<TXamlTextEdit>): Boolean;
begin
  Result := False;
  if (AEditor = nil) or (Length(AEdits) = 0) then
    Exit;
  try
    var Writer := AEditor.CreateUndoableWriter;
    for var E in AEdits do
    begin
      Writer.CopyTo(ByteCount(AOld, E.Pos - 1));
      if E.Len > 0 then
        Writer.DeleteTo(ByteCount(AOld, E.Pos + E.Len - 1));
      if E.Text <> '' then
        Writer.Insert(PAnsiChar(UTF8String(E.Text)));
    end;
    Writer := nil;
    Result := True;
  except
    on E: Exception do
      XamlLog(XamlLabel(ExtractFileName(AEditor.FileName), E.Message));
  end;
end;

function XamlReplaceText(const AEditor: IOTASourceEditor; const ANew: string): Boolean;
begin
  Result := False;
  if AEditor = nil then
    Exit;
  var Old := XamlReaderText(AEditor.CreateReader);
  // fins de ligne du tampon (Monaco ou l'aperçu peuvent rendre des LF)
  var New := ANew.Replace(#13#10, #10).Replace(#13, #10);
  if XamlEolOf(Old) = #13#10 then
    New := New.Replace(#10, #13#10);
  if Old = New then
    Exit;
  // préfixe et suffixe communs : seule la partie qui diffère est remplacée
  var Start := 0;
  var Max := Length(Old);
  if Length(New) < Max then
    Max := Length(New);
  while (Start < Max) and (Old[Start + 1] = New[Start + 1]) do
    Inc(Start);
  // jamais entre les deux moitiés d'une paire de substitution
  if (Start > 0) and Old[Start].IsHighSurrogate then
    Dec(Start);
  var EndOld := Length(Old);
  var EndNew := Length(New);
  while (EndOld > Start) and (EndNew > Start) and (Old[EndOld] = New[EndNew]) do
  begin
    Dec(EndOld);
    Dec(EndNew);
  end;
  if (EndOld < Length(Old)) and Old[EndOld + 1].IsLowSurrogate then
  begin
    Inc(EndOld);
    Inc(EndNew);
  end;
  var Edit: TXamlTextEdit;
  Edit.Pos := Start + 1;
  Edit.Len := EndOld - Start;
  Edit.Text := Copy(New, Start + 1, EndNew - Start);
  Result := XamlApplyEdits(AEditor, Old, [Edit]);
end;

end.
