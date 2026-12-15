unit uIconProvider;

interface

uses
  Winapi.Windows,
  System.Classes,
  System.Generics.Collections,
  FMX.Graphics,
  FMX.ImgList;

type
  TIconProvider = class
  private
    class var FCache: TDictionary<string, TBitmap>;
    class function HIconToBitmap(AHIcon: HICON): TBitmap; static;
    class function TryRegistryIcon(const AKey: string; out AHIcon: HICON): Boolean; static;
    class function TryShellIcon(const AKey: string; out AHIcon: HICON): Boolean; static;
  public
    class function GetIcon(const AKey: string): TBitmap;
    class function GetUIButtonIcon(const AName: string; AThemeIndex: Integer): TBitmap;
    class function CreateButtonImageList(AOwner: TComponent; const AName: string; AThemeIndex: Integer): TImageList;
    class procedure ClearCache;
  end;

implementation

uses
  Winapi.ShellAPI,
  System.SysUtils,
  System.Types,
  System.UITypes,
  System.Win.Registry,
  FMX.MultiResBitmap,
  FMX.Types;

type
  TBGRA = packed record
    B: Byte;
    G: Byte;
    R: Byte;
    A: Byte;
  end;
  PBGRA = ^TBGRA;

function CreateUpFolderBitmap: TBitmap;
begin
  Result := TBitmap.Create(16, 16);
  Result.Clear(TAlphaColorRec.Null);
  Result.Canvas.BeginScene;
  try
    Result.Canvas.Fill.Kind := TBrushKind.Solid;
    Result.Canvas.Stroke.Kind := TBrushKind.Solid;
    Result.Canvas.Fill.Color := TAlphaColor($FF005A9E);
    Result.Canvas.FillRect(RectF(1, 3, 7, 6), 1);
    Result.Canvas.Fill.Color := TAlphaColor($FF0078D7);
    Result.Canvas.FillRect(RectF(1, 5, 15, 14), 1);
    Result.Canvas.Stroke.Color := TAlphaColorRec.White;
    Result.Canvas.Stroke.Thickness := 2;
    Result.Canvas.DrawLine(PointF(8, 12), PointF(8, 5), 1);
    Result.Canvas.DrawLine(PointF(8, 5), PointF(5, 8), 1);
    Result.Canvas.DrawLine(PointF(8, 5), PointF(11, 8), 1);
  finally
    Result.Canvas.EndScene;
  end;
end;

function CreateFolderBitmap: TBitmap;
begin
  Result := TBitmap.Create(16, 16);
  Result.Clear(TAlphaColorRec.Null);
  Result.Canvas.BeginScene;
  try
    Result.Canvas.Fill.Kind := TBrushKind.Solid;
    Result.Canvas.Stroke.Kind := TBrushKind.None;
    Result.Canvas.Fill.Color := TAlphaColor($FF005A9E);
    Result.Canvas.FillRect(RectF(1, 2, 7, 5), 1);
    Result.Canvas.Fill.Color := TAlphaColor($FF0078D7);
    Result.Canvas.FillRect(RectF(1, 4, 15, 14), 1);
    Result.Canvas.Fill.Color := TAlphaColor($FF4FA3F0);
    Result.Canvas.FillRect(RectF(2, 5, 14, 7), 1);
  finally
    Result.Canvas.EndScene;
  end;
end;

class function TIconProvider.HIconToBitmap(AHIcon: HICON): TBitmap;
var
  Info: TIconInfo;
  GdiBitmap: Winapi.Windows.TBitmap;
  W, H, RowBytes, X, Y: Integer;
  Header: TBitmapInfo;
  Bits: Pointer;
  Data: TBitmapData;
  Source: PBGRA;
  Color: TAlphaColorRec;
  DC: HDC;
begin
  Result := nil;
  if (AHIcon = 0) or not GetIconInfo(AHIcon, Info) then
    Exit;
  try
    W := 16;
    H := 16;
    if Info.hbmColor <> 0 then
    begin
      FillChar(GdiBitmap, SizeOf(GdiBitmap), 0);
      if GetObject(Info.hbmColor, SizeOf(GdiBitmap), @GdiBitmap) <> 0 then
      begin
        if GdiBitmap.bmWidth > 0 then
          W := GdiBitmap.bmWidth;
        if GdiBitmap.bmHeight > 0 then
          H := GdiBitmap.bmHeight;
      end;
    end
    else if Info.hbmMask <> 0 then
    begin
      FillChar(GdiBitmap, SizeOf(GdiBitmap), 0);
      if GetObject(Info.hbmMask, SizeOf(GdiBitmap), @GdiBitmap) <> 0 then
      begin
        if GdiBitmap.bmWidth > 0 then
          W := GdiBitmap.bmWidth;
        if GdiBitmap.bmHeight > 0 then
          H := GdiBitmap.bmHeight div 2;
      end;
    end;
    if (W <= 0) or (H <= 0) then
      Exit;

    RowBytes := ((W * 32 + 31) div 32) * 4;
    GetMem(Bits, RowBytes * H);
    try
      FillChar(Bits^, RowBytes * H, 0);
      FillChar(Header, SizeOf(Header), 0);
      Header.bmiHeader.biSize := SizeOf(TBitmapInfoHeader);
      Header.bmiHeader.biWidth := W;
      Header.bmiHeader.biHeight := -H;
      Header.bmiHeader.biPlanes := 1;
      Header.bmiHeader.biBitCount := 32;
      Header.bmiHeader.biCompression := BI_RGB;
      DC := GetDC(0);
      try
        if Info.hbmColor = 0 then
          Exit;
        GetDIBits(DC, Info.hbmColor, 0, H, Bits, Header, DIB_RGB_COLORS);
      finally
        ReleaseDC(0, DC);
      end;

      Result := TBitmap.Create(W, H);
      if not Result.Map(TMapAccess.Write, Data) then
      begin
        Result.Free;
        Result := nil;
        Exit;
      end;
      try
        for Y := 0 to H - 1 do
        begin
          Source := PBGRA(PByte(Bits) + Y * RowBytes);
          for X := 0 to W - 1 do
          begin
            FillChar(Color, SizeOf(Color), 0);
            Color.A := Source.A;
            Color.R := Source.R;
            Color.G := Source.G;
            Color.B := Source.B;
            Data.SetPixel(X, Y, TAlphaColor(Color));
            Inc(Source);
          end;
        end;
      finally
        Result.Unmap(Data);
      end;
    finally
      FreeMem(Bits);
    end;
  finally
    if Info.hbmColor <> 0 then
      DeleteObject(Info.hbmColor);
    if Info.hbmMask <> 0 then
      DeleteObject(Info.hbmMask);
  end;
end;

class function TIconProvider.TryRegistryIcon(const AKey: string; out AHIcon: HICON): Boolean;
var
  Reg: TRegistry;
  KeyName, Location, FileName: string;
  Index, Comma: Integer;
  LargeIcon: HICON;
begin
  Result := False;
  AHIcon := 0;
  if AKey = '<file>' then
    Exit;
  if AKey = '<folder>' then
    KeyName := 'Folder'
  else if AKey[1] = '.' then
    KeyName := AKey
  else
    Exit;

  Reg := TRegistry.Create(KEY_READ);
  try
    Reg.RootKey := HKEY_CLASSES_ROOT;
    Location := '';
    if Reg.OpenKeyReadOnly(KeyName) then
    begin
      Location := Reg.ReadString('DefaultIcon');
      Reg.CloseKey;
    end;
    if (Location = '') and (KeyName <> 'Folder') then
    begin
      if Reg.OpenKeyReadOnly('SystemFileAssociations\' + KeyName) then
      begin
        Location := Reg.ReadString('DefaultIcon');
        Reg.CloseKey;
      end;
    end;
  finally
    Reg.Free;
  end;

  if Location = '' then
    Exit;
  Comma := LastDelimiter(',', Location);
  if Comma > 1 then
  begin
    FileName := Trim(Copy(Location, 1, Comma - 1));
    if not TryStrToInt(Trim(Copy(Location, Comma + 1, MaxInt)), Index) then
      Index := 0;
  end
  else
  begin
    FileName := Trim(Location);
    Index := 0;
  end;
  if (FileName <> '') and (FileName[1] = '"') then
  begin
    Delete(FileName, 1, 1);
    if (FileName <> '') and (FileName[Length(FileName)] = '"') then
      Delete(FileName, Length(FileName), 1);
  end;
  FileName := StringReplace(FileName, '%SystemRoot%',
    GetEnvironmentVariable('SystemRoot'), [rfIgnoreCase, rfReplaceAll]);
  FileName := StringReplace(FileName, '%windir%',
    GetEnvironmentVariable('windir'), [rfIgnoreCase, rfReplaceAll]);
  if not FileExists(FileName) then
    Exit;
  LargeIcon := 0;
  Result := ExtractIconEx(PChar(FileName), Index, LargeIcon, AHIcon, 1) > 0;
  if LargeIcon <> 0 then
    DestroyIcon(LargeIcon);
end;

class function TIconProvider.TryShellIcon(const AKey: string; out AHIcon: HICON): Boolean;
var
  Info: TSHFileInfo;
  FakePath, Extension: string;
  Attributes, Flags: DWORD;
begin
  FillChar(Info, SizeOf(Info), 0);
  if AKey = '<folder>' then
  begin
    FakePath := 'C:\SapiemFolder';
    Attributes := FILE_ATTRIBUTE_DIRECTORY;
  end
  else
  begin
    Extension := AKey;
    if Extension = '<file>' then
      Extension := '';
    FakePath := 'C:\SapiemFile' + Extension;
    Attributes := FILE_ATTRIBUTE_NORMAL;
  end;
  Flags := SHGFI_ICON or SHGFI_SMALLICON or SHGFI_USEFILEATTRIBUTES;
  Result := SHGetFileInfo(PChar(FakePath), Attributes, Info, SizeOf(Info), Flags) <> 0;
  if Result then
    AHIcon := Info.hIcon
  else
    AHIcon := 0;
end;

function CreateCloseButtonBitmap(AThemeIndex: Integer): TBitmap;
var
  Color: TAlphaColor;
begin
  if AThemeIndex = 0 then
    Color := TAlphaColor($FF1F2933)
  else
    Color := TAlphaColor($FFEAF2FF);
  Result := TBitmap.Create(20, 20);
  Result.Clear(TAlphaColorRec.Null);
  Result.Canvas.BeginScene;
  try
    Result.Canvas.Stroke.Kind := TBrushKind.Solid;
    Result.Canvas.Stroke.Color := Color;
    Result.Canvas.Stroke.Thickness := 1.5;
    Result.Canvas.DrawLine(PointF(6, 6), PointF(14, 14), 1);
    Result.Canvas.DrawLine(PointF(14, 6), PointF(6, 14), 1);
  finally
    Result.Canvas.EndScene;
  end;
end;

class function TIconProvider.GetUIButtonIcon(const AName: string; AThemeIndex: Integer): TBitmap;
var
  Key: string;
begin
  Key := 'ui_' + AName + '_' + IntToStr(AThemeIndex);
  if FCache.TryGetValue(Key, Result) then
    Exit;
  Result := CreateCloseButtonBitmap(AThemeIndex);
  FCache.Add(Key, Result);
end;

class function TIconProvider.CreateButtonImageList(AOwner: TComponent; const AName: string; AThemeIndex: Integer): TImageList;
var
  Bitmap: TBitmap;
  SourceItem: TCustomSourceItem;
  BitmapItem: TCustomBitmapItem;
  DestinationItem: TCustomDestinationItem;
  Layer: TLayer;
  ImageName: string;
begin
  Result := TImageList.Create(AOwner);
  Bitmap := GetUIButtonIcon(AName, AThemeIndex);
  ImageName := 'ui_' + AName;
  SourceItem := Result.Source.Add;
  SourceItem.Name := ImageName;
  SourceItem.MultiResBitmap.SizeKind := TSizeKind.Custom;
  SourceItem.MultiResBitmap.Width := Bitmap.Width;
  SourceItem.MultiResBitmap.Height := Bitmap.Height;
  BitmapItem := SourceItem.MultiResBitmap.Add;
  BitmapItem.Scale := 1;
  BitmapItem.Bitmap.Assign(Bitmap);
  BitmapItem.Dormant := False;
  DestinationItem := Result.Destination.Add;
  Layer := DestinationItem.Layers.Add;
  Layer.Name := ImageName;
  Layer.SourceRect.Rect := RectF(0, 0, Bitmap.Width, Bitmap.Height);
end;

class function TIconProvider.GetIcon(const AKey: string): TBitmap;
var
  Bitmap: TBitmap;
  Icon: HICON;
begin
  if FCache.TryGetValue(AKey, Result) then
    Exit;
  if AKey = '<up>' then
  begin
    Result := CreateUpFolderBitmap;
    FCache.Add(AKey, Result);
    Exit;
  end;
  if AKey = '<folder>' then
  begin
    Result := CreateFolderBitmap;
    FCache.Add(AKey, Result);
    Exit;
  end;
  Icon := 0;
  Bitmap := nil;
  if TryRegistryIcon(AKey, Icon) or TryShellIcon(AKey, Icon) then
  begin
    if Icon <> 0 then
    begin
      Bitmap := HIconToBitmap(Icon);
      DestroyIcon(Icon);
    end;
  end;
  if Bitmap = nil then
  begin
    Bitmap := TBitmap.Create(16, 16);
    Bitmap.Clear(TAlphaColor($FF2A313B));
  end;
  FCache.Add(AKey, Bitmap);
  Result := Bitmap;
end;

class procedure TIconProvider.ClearCache;
var
  Pair: TPair<string, TBitmap>;
begin
  for Pair in FCache do
    Pair.Value.Free;
  FCache.Clear;
end;

initialization
  TIconProvider.FCache := TDictionary<string, TBitmap>.Create;

finalization
  TIconProvider.ClearCache;
  TIconProvider.FCache.Free;

end.
