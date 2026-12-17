{==============================================================================
  Модуль: VCLJDTypeTGamma.pas
  Назначение: Интерактивный редактор многоузловых цветовых палитр и гаммы
  Среда разработки: Delphi 13 (Athens) / Delphi 12 / 11
  Компоненты: VCL, Graphics32 (GR32, GR32_Image, GR32_ColorPicker), JVCL (JvInspector)
  Совместимость: Аппаратура каротажа LWD121-2ННК-ГГКЛП
  Особенности: 
    1. Автоматическое сохранение и загрузка состояния узлов, гаммы и контраста в TWaveParam
    2. TComboBox с FCanClose = False при DropDown (не закрывает форму)
    3. clSelectedColor OnChanged без устаревших событий
    4. Защита от ошибки компилятора dcc32 F2069 (Line too long)
==============================================================================}
unit VCLJDTypeTGamma;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes,
  System.Math, System.Generics.Collections, System.Generics.Defaults,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.ComCtrls, Vcl.StdCtrls,
  Vcl.ExtCtrls,
  GR32, GR32_Image, GR32_ColorPicker,
  VCL.JDType.Form, CustomPlot, JvExControls, JvInspector, JvComponentBase,
  JDtools, debug_except;

type
  { Описание контрольного узла градиента }
  TColorStop = record
    Pos: Single;     // Позиция узла: 0.0 .. 1.0 (соответствует индексу -128 .. 127)
    Color: TColor32; // Цвет в формате Graphics32 ($AARRGGBB)
    class function Create(APos: Single; AColor: TColor32): TColorStop; static;
  end;

  { Главная форма инспектора палитры гаммы }
  TJDTypeFormGamma = class(TJDTypeForm<TGammaProp>)
    cbPresets: TComboBox;         // Выпадающий список пресетов палитры
    pbGradient: TPaintBox32;      // Интерактивная шкала с узлами
    pb: TPaintBox32;              // Вертикальный 256-уровневый буфер LUT
    clSelectedColor: TColorPickerGTK; // Выбор цвета активного узла
    tbAlpha: TTrackBar;           // Прозрачность активного узла (0..255)
    tbGamma: TTrackBar;           // Гамма-экспонента (20..300 -> 0.2 .. 3.0)
    tbContrast: TTrackBar;        // Контраст (-50..+50)
    btnDelNode: TButton;          // Удалить выбранный узел
    btnReverse: TButton;          // Реверс палитры
    btnDistribute: TButton;       // Равномерное распределение
    
    lblAlpha: TLabel;
    lblAlphaVal: TLabel;
    lblGamma: TLabel;
    lblGammaVal: TLabel;
    lblContrast: TLabel;
    lblContrastVal: TLabel;
    lblSelectedNode: TLabel;
    Bevel1: TBevel;
    Bevel2: TBevel;

    procedure FormCreate(Sender: TObject);
    procedure pbGradientPaintBuffer(Sender: TObject);
    procedure pbGradientMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure pbGradientMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure pbGradientMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure pbPaintBuffer(Sender: TObject);
    procedure clSelectedColorChange(Sender: TObject);
    procedure clSelectedColorChanged(Sender: TObject);
    procedure tbAlphaChange(Sender: TObject);
    procedure tbGammaChange(Sender: TObject);
    procedure tbContrastChange(Sender: TObject);
    procedure cbPresetsChange(Sender: TObject);
    procedure btnDelNodeClick(Sender: TObject);
    procedure btnReverseClick(Sender: TObject);
    procedure btnDistributeClick(Sender: TObject);
    procedure AllChange(Sender: TObject);
    procedure AllDropDown(Sender: TObject);
    procedure AllCloseUp(Sender: TObject);
  private
    class var CurrentWaveParam: TWaveParam;
    FWaveParam: TWaveParam;
    FStops: TArray<TColorStop>;
    FSelectedStopIdx: Integer;
    FIsDragging: Boolean;
    FGammaExp: Single;
    FContrast: Integer;
    FUpdatingControls: Boolean;

    function GetGradientRect: TRect;
    function GetNodeX(APos: Single): Integer;
    function GetPosFromX(X: Integer): Single;
    function FindNodeAt(X, Y: Integer): Integer;
    procedure SortStops;
    function InterpolateColor(const S1, S2: TColorStop; T: Single): TColor32;
    function GetColorAt(NormPos: Single): TColor32;
    procedure UpdateControlsFromSelectedStop;
    procedure SetGamma(const Value: TGamma);
    function GetGamma: TGamma;
    procedure UpdateGamma;
    procedure PaintBuffer;
    procedure PaintGradientBar;
    procedure LoadPreset(PresetIndex: Integer);

    // Сериализация и загрузка состояния из TWaveParam
    procedure LoadFromWaveParam(AWaveParam: TWaveParam);
    procedure SaveToWaveParam(AWaveParam: TWaveParam);
    function SerializeStops(const Stops: TArray<TColorStop>): string;
    function DeserializeStops(const S: string): TArray<TColorStop>;
  protected
    procedure AfteSetData; override;
    procedure DoDataChanged; override;
  public
    property Gamma: TGamma read GetGamma write SetGamma;
    class function StrToGamma(const StrGamma: string): TGamma;
    class function GammaToStr(const AGamma: TGamma): string;
    class procedure ExecuteWave(const Pos: TPoint; AWaveParam: TWaveParam;
      const Data: TGammaProp; Proc: TProc<TGammaProp>);
  end;

  { Элемент инспектора JvInspector для отображения градиента }
  TInspGammaItem = class(TJvCustomInspectorItem)
  public
    constructor Create(const AParent: TJvCustomInspectorItem; const AData: TJvCustomInspectorData); override;
    procedure DrawValue(const ACanvas: TCanvas); override;
    procedure Edit; override;
    procedure InitEdit; override;
    procedure DoneEdit(const CancelEdits: Boolean = False); override;
  end;

implementation

{$R *.dfm}

{ TColorStop }

class function TColorStop.Create(APos: Single; AColor: TColor32): TColorStop;
begin
  Result.Pos := EnsureRange(APos, 0.0, 1.0);
  Result.Color := AColor;
end;

{ TJDTypeFormGamma }

procedure TJDTypeFormGamma.FormCreate(Sender: TObject);
begin
  inherited;
  FWaveParam := CurrentWaveParam;
  CurrentWaveParam := nil; // Сброс глобальной ссылки

  FSelectedStopIdx := 0;
  FIsDragging := False;
  FGammaExp := 1.0;
  FContrast := 0;
  FUpdatingControls := False;

  if Assigned(cbPresets) and (cbPresets.Items.Count > 0) then
    cbPresets.ItemIndex := 0;

  // Если у параметра еще нет сохраненных узлов - ставим дефолтный пресет
  if not Assigned(FWaveParam) or (FWaveParam.StoredNodes = '') then
    LoadPreset(0);
end;

class procedure TJDTypeFormGamma.ExecuteWave(const Pos: TPoint; AWaveParam: TWaveParam;
  const Data: TGammaProp; Proc: TProc<TGammaProp>);
begin
  CurrentWaveParam := AWaveParam;
  inherited Execute(Pos, Data, Proc);
end;

function TJDTypeFormGamma.SerializeStops(const Stops: TArray<TColorStop>): string;
var
  i: Integer;
  sb: TStringBuilder;
  fs: TFormatSettings;
begin
  fs := TFormatSettings.Invariant;
  sb := TStringBuilder.Create;
  try
    for i := 0 to High(Stops) do
    begin
      if i > 0 then sb.Append(';');
      sb.Append(Format('%.4f=$%s', [Stops[i].Pos, IntToHex(Stops[i].Color, 8)], fs));
    end;
    Result := sb.ToString;
  finally
    sb.Free;
  end;
end;

function TJDTypeFormGamma.DeserializeStops(const S: string): TArray<TColorStop>;
var
  parts, pair: TArray<string>;
  i: Integer;
  p: Single;
  c: TColor32;
  fs: TFormatSettings;
begin
  Result := nil;
  if S = '' then Exit;
  fs := TFormatSettings.Invariant;
  parts := S.Split([';'], TStringSplitOptions.ExcludeEmpty);
  SetLength(Result, Length(parts));
  for i := 0 to High(parts) do
  begin
    pair := parts[i].Split(['='], TStringSplitOptions.ExcludeEmpty);
    if Length(pair) = 2 then
    begin
      p := StrToFloatDef(pair[0], 0.0, fs);
      if pair[1].StartsWith('$') then
        c := TColor32(('$' + pair[1].Substring(1)).ToInteger)
      else
        c := TColor32(('$' + pair[1]).ToInteger);
      Result[i] := TColorStop.Create(p, c);
    end
    else
      Result[i] := TColorStop.Create(0.0, clWhite32);
  end;
end;

procedure TJDTypeFormGamma.SaveToWaveParam(AWaveParam: TWaveParam);
begin
  if not Assigned(AWaveParam) then Exit;
  AWaveParam.StoredNodes := SerializeStops(FStops);
  AWaveParam.StoredGammaExp := FGammaExp;
  AWaveParam.StoredContrast := FContrast;
  if Assigned(cbPresets) then
    AWaveParam.StoredPresetIdx := cbPresets.ItemIndex;
end;

procedure TJDTypeFormGamma.LoadFromWaveParam(AWaveParam: TWaveParam);
var
  loadedStops: TArray<TColorStop>;
begin
  if not Assigned(AWaveParam) then Exit;

  if AWaveParam.StoredNodes <> '' then
  begin
    loadedStops := DeserializeStops(AWaveParam.StoredNodes);
    if Length(loadedStops) >= 2 then
      FStops := loadedStops;
  end;

  if AWaveParam.StoredGammaExp > 0 then
    FGammaExp := AWaveParam.StoredGammaExp
  else
    FGammaExp := 1.0;

  FContrast := AWaveParam.StoredContrast;

  tbGamma.Position := Max(tbGamma.Min, Min(tbGamma.Max, Round(FGammaExp * 100.0)));
  lblGammaVal.Caption := Format('%.2f', [FGammaExp]);

  tbContrast.Position := Max(tbContrast.Min, Min(tbContrast.Max, FContrast));
  lblContrastVal.Caption := Format('%+d%%', [FContrast]);

  if Assigned(cbPresets) and (AWaveParam.StoredPresetIdx >= 0) and (AWaveParam.StoredPresetIdx < cbPresets.Items.Count) then
    cbPresets.ItemIndex := AWaveParam.StoredPresetIdx;

  if Length(FStops) > 0 then
    FSelectedStopIdx := 0;

  UpdateControlsFromSelectedStop;
end;

procedure TJDTypeFormGamma.AfteSetData;
begin
  inherited;
  if Assigned(FWaveParam) and (FWaveParam.StoredNodes <> '') then
  begin
    // Загрузка сохраненных пользовательских узлов, гаммы, контраста и пресета
    LoadFromWaveParam(FWaveParam);
  end
  else
  begin
    try
      if Length(FEditData) > 0 then
        Gamma := StrToGamma(string(FEditData));
    except
      LoadPreset(0);
    end;
  end;
  PaintBuffer;
  PaintGradientBar;
end;

procedure TJDTypeFormGamma.DoDataChanged;
begin
  if SetData then Exit;
  UpdateGamma;
  if Assigned(FWaveParam) then
    SaveToWaveParam(FWaveParam);
  inherited;
  PaintBuffer;
  PaintGradientBar;
end;

function TJDTypeFormGamma.GetGamma: TGamma;
begin
  Result := StrToGamma(string(FEditData));
end;

procedure TJDTypeFormGamma.SetGamma(const Value: TGamma);
begin
  FEditData := GammaToStr(Value);
end;

class function TJDTypeFormGamma.StrToGamma(const StrGamma: string): TGamma;
var
  i: Integer;
  a: TArray<string>;
begin
  a := StrGamma.Split([','], TStringSplitOptions.ExcludeEmpty);
  if Length(a) <> 256 then
    raise Exception.Create('Неверный размер палитры гаммы (требуется 256 значений)');

  for i := 0 to 255 do
  begin
    if a[i].StartsWith('$') then
      Result[i - 128] := ('$' + a[i].Substring(1)).ToInteger
    else
      Result[i - 128] := ('$' + a[i]).ToInteger;
  end;
end;

class function TJDTypeFormGamma.GammaToStr(const AGamma: TGamma): string;
var
  i: Integer;
  sb: TStringBuilder;
  c: TColor32;
begin
  // Форматирование компактным HEX без ведущих нулей (защита от ошибки F2069 Line too long)
  sb := TStringBuilder.Create;
  try
    for i := 0 to 255 do
    begin
      c := TColor32(AGamma[i - 128]);
      if i > 0 then
        sb.Append(',');
      sb.Append(IntToHex(c, 1));
    end;
    Result := sb.ToString;
  finally
    sb.Free;
  end;
end;

function TJDTypeFormGamma.GetGradientRect: TRect;
begin
  Result := Rect(10, 8, pbGradient.Width - 10, pbGradient.Height - 22);
end;

function TJDTypeFormGamma.GetNodeX(APos: Single): Integer;
var
  R: TRect;
begin
  R := GetGradientRect;
  Result := R.Left + Round(EnsureRange(APos, 0.0, 1.0) * (R.Right - R.Left));
end;

function TJDTypeFormGamma.GetPosFromX(X: Integer): Single;
var
  R: TRect;
begin
  R := GetGradientRect;
  if R.Right = R.Left then Exit(0.0);
  Result := EnsureRange((X - R.Left) / (R.Right - R.Left), 0.0, 1.0);
end;

function TJDTypeFormGamma.FindNodeAt(X, Y: Integer): Integer;
var
  i, nodeX, nodeY: Integer;
  R: TRect;
begin
  R := GetGradientRect;
  nodeY := R.Bottom + 10;

  for i := High(FStops) downto 0 do
  begin
    nodeX := GetNodeX(FStops[i].Pos);
    if (Abs(X - nodeX) <= 8) and (Y >= R.Bottom - 2) and (Y <= pbGradient.Height) then
      Exit(i);
  end;
  Result := -1;
end;

procedure TJDTypeFormGamma.SortStops;
var
  selectedStop: TColorStop;
  hasSelection: Boolean;
  i: Integer;
begin
  hasSelection := (FSelectedStopIdx >= 0) and (FSelectedStopIdx <= High(FStops));
  if hasSelection then
    selectedStop := FStops[FSelectedStopIdx];

  TArray.Sort<TColorStop>(FStops, TComparer<TColorStop>.Construct(
    function(const L, R: TColorStop): Integer
    begin
      if L.Pos < R.Pos then Result := -1
      else if L.Pos > R.Pos then Result := 1
      else Result := 0;
    end));

  if hasSelection then
  begin
    for i := 0 to High(FStops) do
    begin
      if (Abs(FStops[i].Pos - selectedStop.Pos) < 0.001) and (FStops[i].Color = selectedStop.Color) then
      begin
        FSelectedStopIdx := i;
        Break;
      end;
    end;
  end;
end;

function TJDTypeFormGamma.InterpolateColor(const S1, S2: TColorStop; T: Single): TColor32;
var
  A1, R1, G1, B1, A2, R2, G2, B2: Byte;
  smoothT: Single;
begin
  T := EnsureRange(T, 0.0, 1.0);
  smoothT := T * T * (3.0 - 2.0 * T);

  A1 := (S1.Color shr 24) and $FF;
  R1 := (S1.Color shr 16) and $FF;
  G1 := (S1.Color shr 8) and $FF;
  B1 := S1.Color and $FF;

  A2 := (S2.Color shr 24) and $FF;
  R2 := (S2.Color shr 16) and $FF;
  G2 := (S2.Color shr 8) and $FF;
  B2 := S2.Color and $FF;

  Result := (Round(A1 + (A2 - A1) * smoothT) shl 24) or
            (Round(R1 + (R2 - R1) * smoothT) shl 16) or
            (Round(G1 + (G2 - G1) * smoothT) shl 8) or
             Round(B1 + (B2 - B1) * smoothT);
end;

function TJDTypeFormGamma.GetColorAt(NormPos: Single): TColor32;
var
  i: Integer;
  span, localT: Single;
begin
  if Length(FStops) = 0 then Exit(clWhite32);
  if Length(FStops) = 1 then Exit(FStops[0].Color);

  NormPos := EnsureRange(NormPos, 0.0, 1.0);

  if FGammaExp > 0 then
    NormPos := Power(NormPos, 1.0 / FGammaExp);

  if NormPos <= FStops[0].Pos then Exit(FStops[0].Color);
  if NormPos >= FStops[High(FStops)].Pos then Exit(FStops[High(FStops)].Color);

  for i := 0 to High(FStops) - 1 do
  begin
    if (NormPos >= FStops[i].Pos) and (NormPos <= FStops[i + 1].Pos) then
    begin
      span := FStops[i + 1].Pos - FStops[i].Pos;
      if span > 0.0001 then
        localT := (NormPos - FStops[i].Pos) / span
      else
        localT := 0.0;
      Exit(InterpolateColor(FStops[i], FStops[i + 1], localT));
    end;
  end;

  Result := FStops[High(FStops)].Color;
end;

procedure TJDTypeFormGamma.UpdateControlsFromSelectedStop;
var
  c: TColor32;
begin
  if (FSelectedStopIdx < 0) or (FSelectedStopIdx > High(FStops)) then Exit;

  FUpdatingControls := True;
  try
    c := FStops[FSelectedStopIdx].Color;
    clSelectedColor.SelectedColor := c;
    tbAlpha.Position := (c shr 24) and $FF;
    lblAlphaVal.Caption := IntToStr(tbAlpha.Position);
    lblSelectedNode.Caption := Format('Узел %d / %d (%.1f%%)',
      [FSelectedStopIdx + 1, Length(FStops), FStops[FSelectedStopIdx].Pos * 100.0]);
  finally
    FUpdatingControls := False;
  end;
end;

procedure TJDTypeFormGamma.PaintGradientBar;
var
  R: TRect;
  W, H, x, i, nodeX, arrowY: Integer;
  t: Single;
  C: TColor32;
  IsSel: Boolean;
begin
  if not Assigned(pbGradient.Buffer.Bits) then Exit;

  W := pbGradient.Width;
  H := pbGradient.Height;
  R := GetGradientRect;

  pbGradient.Buffer.FillRect(0, 0, W, H, Color32(clBtnFace));

  for x := R.Left to R.Right - 1 do
  begin
    t := (x - R.Left) / Max(1, R.Right - R.Left);
    C := GetColorAt(t);
    pbGradient.Buffer.VertLineT(x, R.Top, R.Bottom, C);
  end;

  pbGradient.Buffer.FrameRectTS(R.Left - 1, R.Top - 1, R.Right + 1, R.Bottom + 1, Color32(clGray));

  for i := 0 to High(FStops) do
  begin
    nodeX := GetNodeX(FStops[i].Pos);
    arrowY := R.Bottom + 2;
    IsSel := (i = FSelectedStopIdx);

    pbGradient.Buffer.Pixel[nodeX, arrowY] := clBlack32;
    pbGradient.Buffer.HorzLineT(nodeX - 1, arrowY + 1, nodeX + 1, clBlack32);
    pbGradient.Buffer.HorzLineT(nodeX - 2, arrowY + 2, nodeX + 2, clBlack32);
    pbGradient.Buffer.HorzLineT(nodeX - 3, arrowY + 3, nodeX + 3, clBlack32);

    pbGradient.Buffer.FillRect(nodeX - 5, arrowY + 4, nodeX + 6, arrowY + 15, FStops[i].Color);

    if IsSel then
    begin
      pbGradient.Buffer.FrameRectTS(nodeX - 6, arrowY + 3, nodeX + 7, arrowY + 16, clRed32);
      pbGradient.Buffer.FrameRectTS(nodeX - 7, arrowY + 2, nodeX + 8, arrowY + 17, clYellow32);
    end
    else
      pbGradient.Buffer.FrameRectTS(nodeX - 5, arrowY + 4, nodeX + 6, arrowY + 15, clBlack32);
  end;

  pbGradient.Repaint;
end;

procedure TJDTypeFormGamma.pbGradientPaintBuffer(Sender: TObject);
begin
  PaintGradientBar;
end;

procedure TJDTypeFormGamma.pbGradientMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  hitIdx: Integer;
  R: TRect;
  newPos: Single;
  newColor: TColor32;
begin
  if Button <> mbLeft then Exit;

  hitIdx := FindNodeAt(X, Y);
  if hitIdx >= 0 then
  begin
    FSelectedStopIdx := hitIdx;
    FIsDragging := True;
    UpdateControlsFromSelectedStop;
    PaintGradientBar;
    Exit;
  end;

  R := GetGradientRect;
  if (X >= R.Left) and (X <= R.Right) and (Y >= R.Top) and (Y <= R.Bottom + 4) then
  begin
    newPos := GetPosFromX(X);
    newColor := GetColorAt(newPos);
    SetLength(FStops, Length(FStops) + 1);
    FStops[High(FStops)] := TColorStop.Create(newPos, newColor);
    SortStops;

    FSelectedStopIdx := FindNodeAt(X, R.Bottom + 5);
    FIsDragging := True;
    UpdateControlsFromSelectedStop;
    DoDataChanged;
  end;
end;

procedure TJDTypeFormGamma.pbGradientMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
var
  newPos: Single;
begin
  if not FIsDragging or (FSelectedStopIdx < 0) or (FSelectedStopIdx > High(FStops)) then Exit;

  newPos := GetPosFromX(X);
  FStops[FSelectedStopIdx].Pos := newPos;
  SortStops;
  UpdateControlsFromSelectedStop;
  DoDataChanged;
end;

procedure TJDTypeFormGamma.pbGradientMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if Button = mbLeft then
    FIsDragging := False;
end;

procedure TJDTypeFormGamma.PaintBuffer;
var
  i, pbw: Integer;
  g: TGamma;
begin
  g := Gamma;
  pbw := pb.Width;
  pb.Buffer.FillRect(0, 0, pbw, pb.Height, clWhite32);
  if not Assigned(pb.Buffer.Bits) then Exit;

  for i := 0 to 255 do
    pb.Buffer.HorzLineT(0, i, pbw, TColor32(g[i - 128]));

  pb.Repaint;
end;

procedure TJDTypeFormGamma.pbPaintBuffer(Sender: TObject);
begin
  PaintBuffer;
end;

procedure TJDTypeFormGamma.UpdateGamma;
var
  i: Integer;
  g: TGamma;
  t: Single;
  C: TColor32;
begin
  for i := 0 to 255 do
  begin
    t := i / 255.0;
    C := GetColorAt(t);
    g[i - 128] := Integer(C);
  end;
  Gamma := g;
end;

procedure TJDTypeFormGamma.clSelectedColorChange(Sender: TObject);
var
  curA: Byte;
  newC: TColor32;
begin
  if FUpdatingControls or (FSelectedStopIdx < 0) or (FSelectedStopIdx > High(FStops)) then Exit;

  curA := (FStops[FSelectedStopIdx].Color shr 24) and $FF;
  newC := clSelectedColor.SelectedColor;
  FStops[FSelectedStopIdx].Color := (TColor32(curA) shl 24) or (newC and $00FFFFFF);

  DoDataChanged;
end;

procedure TJDTypeFormGamma.clSelectedColorChanged(Sender: TObject);
begin
  clSelectedColorChange(Sender);
end;

procedure TJDTypeFormGamma.tbAlphaChange(Sender: TObject);
var
  curRGB: TColor32;
  newA: Byte;
begin
  lblAlphaVal.Caption := IntToStr(tbAlpha.Position);
  if FUpdatingControls or (FSelectedStopIdx < 0) or (FSelectedStopIdx > High(FStops)) then Exit;

  newA := tbAlpha.Position;
  curRGB := FStops[FSelectedStopIdx].Color and $00FFFFFF;
  FStops[FSelectedStopIdx].Color := (TColor32(newA) shl 24) or curRGB;

  DoDataChanged;
end;

procedure TJDTypeFormGamma.tbGammaChange(Sender: TObject);
begin
  FGammaExp := tbGamma.Position / 100.0;
  lblGammaVal.Caption := Format('%.2f', [FGammaExp]);
  DoDataChanged;
end;

procedure TJDTypeFormGamma.tbContrastChange(Sender: TObject);
begin
  FContrast := tbContrast.Position;
  lblContrastVal.Caption := Format('%+d%%', [FContrast]);
  DoDataChanged;
end;

procedure TJDTypeFormGamma.btnDelNodeClick(Sender: TObject);
var
  i: Integer;
begin
  if Length(FStops) <= 2 then
  begin
    ShowMessage('Палитра должна содержать минимум 2 узла');
    Exit;
  end;

  if (FSelectedStopIdx >= 0) and (FSelectedStopIdx <= High(FStops)) then
  begin
    for i := FSelectedStopIdx to High(FStops) - 1 do
      FStops[i] := FStops[i + 1];
    SetLength(FStops, Length(FStops) - 1);
    FSelectedStopIdx := Max(0, Min(FSelectedStopIdx, High(FStops)));
    UpdateControlsFromSelectedStop;
    DoDataChanged;
  end;
end;

procedure TJDTypeFormGamma.btnReverseClick(Sender: TObject);
var
  i: Integer;
begin
  for i := 0 to High(FStops) do
    FStops[i].Pos := 1.0 - FStops[i].Pos;

  SortStops;
  UpdateControlsFromSelectedStop;
  DoDataChanged;
end;

procedure TJDTypeFormGamma.btnDistributeClick(Sender: TObject);
var
  i: Integer;
  step: Single;
begin
  if Length(FStops) < 2 then Exit;

  step := 1.0 / (Length(FStops) - 1);
  for i := 0 to High(FStops) do
    FStops[i].Pos := i * step;

  UpdateControlsFromSelectedStop;
  DoDataChanged;
end;

procedure TJDTypeFormGamma.LoadPreset(PresetIndex: Integer);
begin
  case PresetIndex of
    0: // Имидж плотности (LWD Amber / Copper)
      begin
        SetLength(FStops, 7);
        FStops[0] := TColorStop.Create(0.00, $FF0D0502);
        FStops[1] := TColorStop.Create(0.18, $FF3D1603);
        FStops[2] := TColorStop.Create(0.38, $FF8C3504);
        FStops[3] := TColorStop.Create(0.58, $FFD96E04);
        FStops[4] := TColorStop.Create(0.78, $FFF5A816);
        FStops[5] := TColorStop.Create(0.92, $FFFDE047);
        FStops[6] := TColorStop.Create(1.00, $FFFFFAE8);
        tbGamma.Position := 105;
      end;
    1: // Имидж профиля каверномера (Rainbow / Jet)
      begin
        SetLength(FStops, 7);
        FStops[0] := TColorStop.Create(0.00, $FF000080);
        FStops[1] := TColorStop.Create(0.15, $FF0020D0);
        FStops[2] := TColorStop.Create(0.35, $FF00C0F0);
        FStops[3] := TColorStop.Create(0.50, $FF00E020);
        FStops[4] := TColorStop.Create(0.70, $FFFCEE0A);
        FStops[5] := TColorStop.Create(0.88, $FFF97316);
        FStops[6] := TColorStop.Create(1.00, $FFE11D48);
        tbGamma.Position := 100;
      end;
    2: // Имидж пористости / Акустика (Azurite Blue)
      begin
        SetLength(FStops, 6);
        FStops[0] := TColorStop.Create(0.00, $FF020B24);
        FStops[1] := TColorStop.Create(0.22, $FF0D3880);
        FStops[2] := TColorStop.Create(0.45, $FF1D6FD6);
        FStops[3] := TColorStop.Create(0.70, $FF4CC9F0);
        FStops[4] := TColorStop.Create(0.88, $FFBBF2F6);
        FStops[5] := TColorStop.Create(1.00, $FFFFFFFF);
        tbGamma.Position := 95;
      end;
    3: // Кроссовер Газ / Глина (Литология)
      begin
        SetLength(FStops, 5);
        FStops[0] := TColorStop.Create(0.00, $C878716C);
        FStops[1] := TColorStop.Create(0.30, $B4A8A29E);
        FStops[2] := TColorStop.Create(0.50, $96FBBF24);
        FStops[3] := TColorStop.Create(0.75, $DCF59E0B);
        FStops[4] := TColorStop.Create(1.00, $F0EF4444);
        tbGamma.Position := 100;
      end;
    4: // Поправка плотности (Биполярная Бурый/Синий)
      begin
        SetLength(FStops, 5);
        FStops[0] := TColorStop.Create(0.00, $E61E3A8A);
        FStops[1] := TColorStop.Create(0.45, $B493C5FD);
        FStops[2] := TColorStop.Create(0.50, $28F8FAFC);
        FStops[3] := TColorStop.Create(0.55, $B4FDBA74);
        FStops[4] := TColorStop.Create(1.00, $F09A3412);
        tbGamma.Position := 100;
      end;
    5: // Тепловой (Ironbow / FLIR)
      begin
        SetLength(FStops, 6);
        FStops[0] := TColorStop.Create(0.00, $FF000000);
        FStops[1] := TColorStop.Create(0.20, $FF3B0764);
        FStops[2] := TColorStop.Create(0.45, $FFC026D3);
        FStops[3] := TColorStop.Create(0.70, $FFEA580C);
        FStops[4] := TColorStop.Create(0.88, $FFFDE047);
        FStops[5] := TColorStop.Create(1.00, $FFFFFFFF);
        tbGamma.Position := 110;
      end;
    6: // Градации серого (256 уровней)
      begin
        SetLength(FStops, 2);
        FStops[0] := TColorStop.Create(0.00, $FF000000);
        FStops[1] := TColorStop.Create(1.00, $FFFFFFFF);
        tbGamma.Position := 100;
      end;
  end;

  if Assigned(cbPresets) and (PresetIndex >= 0) and (PresetIndex < cbPresets.Items.Count) then
  begin
    if cbPresets.ItemIndex <> PresetIndex then
      cbPresets.ItemIndex := PresetIndex;
  end;

  FSelectedStopIdx := 0;
  tbContrast.Position := 0;
  UpdateControlsFromSelectedStop;
  DoDataChanged;
end;

procedure TJDTypeFormGamma.cbPresetsChange(Sender: TObject);
begin
  if cbPresets.ItemIndex >= 0 then
    LoadPreset(cbPresets.ItemIndex);
end;

procedure TJDTypeFormGamma.AllChange(Sender: TObject);
begin
  DoDataChanged;
end;

procedure TJDTypeFormGamma.AllCloseUp(Sender: TObject);
begin
  FCanClose := True;
end;

procedure TJDTypeFormGamma.AllDropDown(Sender: TObject);
begin
  FCanClose := False;
end;

{ TInspGammaItem }

constructor TInspGammaItem.Create(const AParent: TJvCustomInspectorItem; const AData: TJvCustomInspectorData);
begin
  inherited;
  Flags := Flags + [iifEditButton];
end;

procedure TInspGammaItem.DrawValue(const ACanvas: TCanvas);
var
  g: TGamma;
  b: TBitmap32;
  r: TRect;
  i: Integer;
begin
  if not Data.HasValue then Exit;
  g := TJDTypeFormGamma.StrToGamma(Data.AsString);
  r := Rects[iprValueArea];
  b := TBitmap32.Create;
  try
    b.SetSize(256, r.Height);
    b.FillRect(0, 0, 255, r.Height, clWhite32);
    for i := 0 to 255 do
      b.VertLineT(i, 0, r.Height, TColor32(g[i - 128]));
    b.DrawTo(ACanvas.Handle, r, b.BoundsRect);
    if Editing then DrawEditor(ACanvas);
  finally
    b.Free;
  end;
end;

procedure TInspGammaItem.Edit;
var
  wp: TWaveParam;
begin
  wp := nil;
  if (Data is TJvInspectorPropData) and (TJvInspectorPropData(Data).Instance is TWaveParam) then
    wp := TWaveParam(TJvInspectorPropData(Data).Instance);

  TJDTypeFormGamma.ExecuteWave(
    TControl(Inspector.Owner).ClientToScreen(Rects[iprEditButton].TopLeft),
    wp,
    TGammaProp(Data.AsString),
    procedure(c: TGammaProp)
    begin
      Data.AsString := c;
    end
  );
end;

procedure TInspGammaItem.DoneEdit(const CancelEdits: Boolean);
begin
  SetEditing(False);
end;

procedure TInspGammaItem.InitEdit;
begin
  SetEditing(CanEdit);
end;

initialization
  with TJvCustomInspectorData.ItemRegister do
  begin
    Add(TJvInspectorTypeInfoRegItem.Create(TInspGammaItem, TypeInfo(TGammaProp)));
  end;

end.
