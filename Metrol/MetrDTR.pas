unit MetrDTR;

interface

 {$M+}

uses DeviceIntf, PluginAPI, ExtendIntf, RootIntf, debug_except, DockIForm, MetrForm, Container, Actns, ExcelImpl, XMLLua, VerySimple.Lua.Lib,
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Math, System.Variants, System.Classes, Vcl.Graphics, Xml.XMLIntf,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, VirtualTrees, Vcl.StdCtrls, Vcl.ExtCtrls, Winapi.ActiveX,
  TeEngine, Series, TeeProcs, Chart, Vcl.Menus, VirtualTrees.Types,
  Vcl.PlatformDefaultStyleActnCtrls, Vcl.ActnPopup, AutoMetr.GK, LuaInclin.Temp.Poly,
  VirtualTrees.BaseAncestorVCL, VirtualTrees.BaseTree, VirtualTrees.AncestorVCL;

type
  TFormDTR = class(TFormMetrolog)
    PanelM: TPanel;
    lbInfo: TLabel;
    Tree: TVirtualStringTree;
    Chart: TChart;
    SeriesR_ro: TLineSeries;
    Splitter: TSplitter;
    lbAlpha: TLabel;
    SeriesLS: TFastLineSeries;
    procedure TreeAddToSelection(Sender: TBaseVirtualTree; Node: PVirtualNode);
    procedure TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex; TextType: TVSTTextType; var CellText: string);
  private
    FColumns: TColumns;
    FFitValid: Boolean;
    FFitOffset, FFitSlope: Double;
//    procedure NParamClick(Sender: TObject);
    class constructor Create;
    class destructor Destroy;
//    class function CallMeth(Instance: TObject; ClassType: TClass; const MethodName: String; var Params: Variant): Variant;
  protected
    procedure InitializeNewForm; override;
    procedure Loaded; override;
    procedure DoStopAtt(AttNode: IXMLNode); override;
    procedure DoUpdateData(NewFileData: Boolean = False); override;
   const
    NICON = 200;
    class function ClassIcon: Integer; override;
    procedure DoUpdateAlpha();
    procedure DoUpdateChart();
//    class function RootNodeName: string; virtual;
//    class function TrrAttributeName: string; virtual;
  public
    [StaticAction('Новая калибровка DTR', 'Метрология', NICON, '0:Метрология.DTR')]
    class procedure DoCreateForm(Sender: IAction); override;
    class function MetrolMame: string; override;
    class function MetrolType: string; override;
//  published
//    class function ExportGKToCalc(L: lua_State): Integer; overload; cdecl; static;
  end;

implementation

{$R *.dfm}

uses {MetrGK.CheckFormSetup,} tools, PatchCart;

{$REGION 'TFormDTR'}
class constructor TFormDTR.Create;
begin
//  TXmlScriptInner.RegisterMethods([
//  'procedure ExportGKToCalc(const TrrFile: string; NewTrr: variant; const GkNgk: string)'
//  ], CallMeth);
end;

class destructor TFormDTR.Destroy;
begin
//  TXmlScriptInner.UnRegisterMethods(CallMeth);
end;

class function TFormDTR.MetrolMame: string;
begin
  Result := 'DTR';
end;

class function TFormDTR.MetrolType: string;
begin
  Result := 'TR_DTR_1'
end;

//procedure TFormGK.NParamClick(Sender: TObject);
//begin
//  if TFormGKCheckSetup.Execute(GetMetr([MetrolType], FileData)) then
//     if TrrFile <> '' then FileData.OwnerDocument.SaveToFile(TrrFile)
//end;

//class function TFormGK.CallMeth(Instance: TObject; ClassType: TClass; const MethodName: String; var Params: Variant): Variant;
//begin
//  if MethodName = 'EXPORTGKTOCALC' then  ExportGKToCalc(Params[0], Params[1], Params[2])
//end;


class function TFormDTR.ClassIcon: Integer;
begin
  Result := NICON
end;

//class function TFormDTR.RootNodeName: string;
//begin
//  Result := 'гк';
//end;
//
//class function TFormDTR.TrrAttributeName: string;
//begin
//  Result := 'kGK';
//end;

procedure TFormDTR.DoUpdateChart;
var
  pv: PVirtualNode;
  p: IXMLNode;
  i, n: Integer;
  x, y, meanX, meanY, dx, sxx, sxy, minX, maxX: Double;
begin
  SeriesR_ro.Clear;
  SeriesLS.Clear;
  FFitValid := False;
  FFitOffset := 0;
  FFitSlope := 0;
  meanX := 0;
  meanY := 0;
  for pv in Tree.Nodes do
  begin
    p := PNodeExData(Tree.GetNodeData(pv)).XMNode;
    if not Assigned(p) then Continue;
    if not p.HasAttribute('EXECUTED') then Continue;
    if not Boolean(p.Attributes['EXECUTED']) then Continue;
    if not p.HasAttribute('R') or not p.HasAttribute('ro') then Continue;
    x := p.Attributes['R'];
    y := p.Attributes['ro'];
    if IsNan(x) or IsInfinite(x) or IsNan(y) or IsInfinite(y) then Continue;
    SeriesR_ro.AddXY(x, y);
    n := SeriesR_ro.Count;
    meanX := meanX + (x - meanX) / n;
    meanY := meanY + (y - meanY) / n;
  end;

  n := SeriesR_ro.Count;
  if n < 2 then Exit;
  sxx := 0;
  sxy := 0;
  minX := Min(0, SeriesR_ro.XValue[0]);
  maxX := Max(0, SeriesR_ro.XValue[0]);
  for i := 0 to n - 1 do
  begin
    x := SeriesR_ro.XValue[i];
    dx := x - meanX;
    sxx := sxx + dx * dx;
    sxy := sxy + dx * (SeriesR_ro.YValue[i] - meanY);
    minX := Min(minX, x);
    maxX := Max(maxX, x);
  end;
  // Least squares with a free intercept: ro = offset + slope * R.
  if sxx <= 0 then Exit;
  FFitSlope := sxy / sxx;
  FFitOffset := meanY - FFitSlope * meanX;
  FFitValid := not (IsNan(FFitSlope) or IsInfinite(FFitSlope)
    or IsNan(FFitOffset) or IsInfinite(FFitOffset));
  if not FFitValid then Exit;
  SeriesLS.AddXY(minX, FFitOffset + FFitSlope * minX);
  SeriesLS.AddXY(maxX, FFitOffset + FFitSlope * maxX);
end;

procedure TFormDTR.DoUpdateAlpha;
var
  pv: PVirtualNode;
  p: IXMLNode;
  count: Integer;
  k, meanK: Double;
begin
  count := 0;
  meanK := 0;
  for pv in Tree.Nodes do
  begin
    p := PNodeExData(Tree.GetNodeData(pv)).XMNode;
    if not Assigned(p) then Continue;
    if not p.HasAttribute('EXECUTED') then Continue;
    if not Boolean(p.Attributes['EXECUTED']) then Continue;
    if not p.HasAttribute('k_met') then Continue;
    k := p.Attributes['k_met'];
    if IsNan(k) or IsInfinite(k) then Continue;
    Inc(count);
    meanK := meanK + (k - meanK) / count;
  end;

  if FFitValid then
    lbAlpha.Caption := Format('  Смещение нуля: %.6g; угол: %.4f°; k_met (МНК): %.6g',
      [FFitOffset, RadToDeg(ArcTan(FFitSlope)), 10 * FFitSlope])
  else
    lbAlpha.Caption := '  МНК: нужны минимум две точки с различными R';
  if count > 0 then
    lbAlpha.Caption := lbAlpha.Caption + Format('; k_met (среднее): %.6g', [meanK])
  else
    lbAlpha.Caption := lbAlpha.Caption + '; k_met (среднее): нет данных';
end;

class procedure TFormDTR.DoCreateForm(Sender: IAction);
begin
  inherited;
end;

procedure TFormDTR.DoStopAtt(AttNode: IXMLNode);
begin
  inherited;
  DoUpdateChart;
  DoUpdateAlpha;
end;

procedure TFormDTR.DoUpdateData(NewFileData: Boolean = False);
begin
  inherited;
  DoUpdateChart;
  DoUpdateAlpha;
end;


procedure TFormDTR.InitializeNewForm;
begin
  FColumns:= TColumns.Create([
   TColumnXML.Create(#8470,'','STEP','',50),
   TColumnXML.Create( #963 ,'', 'sigma'),
   TColumnXML.Create( 'U','Напряжение_РМ.DEV','VALUE','%7.2f'),
   TColumnXML.Create( 'I','Ток_РМ.DEV','VALUE','%7.2f'),
   TColumnXML.Create( #961,'','ro','%7.5f'),
   TColumnXML.Create( 'R','','R','%7.4f'),
   TColumnXML.Create( 'K met' ,'','k_met','%7.2f'),
   TColumnXML.Create( #966,'','fi','%7.1f')]);
  inherited;
end;

procedure TFormDTR.Loaded;
begin
  SetupStepTree(Tree);
  Tree.TreeOptions.MiscOptions := Tree.TreeOptions.MiscOptions + [toEditable];
  Tree.TreeOptions.SelectionOptions := Tree.TreeOptions.SelectionOptions + [toExtendedFocus];
  SetupEditor(procedure (XMNode: IXMLNode; Column: Integer; var allow: Boolean)
  begin
    allow := False;
    if not Assigned(XMNode) or (Column <> 1) then Exit;
    if not XMNode.HasAttribute('EXECUTED') then Exit;
    allow := not Boolean(XMNode.Attributes['EXECUTED']);
  end,
  function (XMNode: IXMLNode; Column: Integer): string
  begin
    Result := FColumns.Get(Column, XMNode);
  end,
  procedure (XMNode: IXMLNode; Column: Integer; const text: string)
  begin
    if not Assigned(XMNode) or (Column <> 1) then Exit;
    if not XMNode.HasAttribute('EXECUTED') then Exit;
    if Boolean(XMNode.Attributes['EXECUTED']) then Exit;
    XMNode.Attributes['sigma'] := Text.ToDouble;
    Tree.Invalidate;
  end);
  if Tree.Header.Columns.Count = 0 then
   begin
     FColumns.SetTreeColumns(Tree);
   end;
  inherited;
  AttestatPanel.Align := alBottom;
  PatchTeeCart(chart);
end;

procedure TFormDTR.TreeAddToSelection(Sender: TBaseVirtualTree; Node: PVirtualNode);
begin
  lbInfo.Caption := PNodeExData(Tree.GetNodeData(Node)).XMNode.Attributes['INFO'];
  AttestatLabel.Caption := 'Аттестация';
end;

procedure TFormDTR.TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex; TextType: TVSTTextType; var CellText: string);
 var
  p: PNodeExData;
  procedure SetData(const path, atr: string; const fmt: string = '');
   var
    V: Variant;
    r: IXMLNode;
  begin
    if path = '' then r := p.XMNode
    else r := GetXNode(p.XMNode, Path);
    if not Assigned(r) then Exit;
    if r.HasAttribute(atr) then V := r.Attributes[atr];
    if not VarIsNull(V) then
     if (fmt <> '') then CellText := Format(fmt,[Double(V)])
     else CellText := V;
  end;
begin
  CellText := '';
  p := Sender.GetNodeData(Node);
  if not Assigned(p.XMNode) or (Column<0) then Exit;
  CellText := FColumns.Get(Column, p.XMNode);
end;
{$ENDREGION}

initialization
  RegisterClass(TFormDTR);
  TRegister.AddType<TFormDTR, IForm>.LiveTime(ltSingletonNamed);
finalization
  GContainer.RemoveModel<TFormDTR>;
end.
