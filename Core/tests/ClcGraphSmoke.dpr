program ClcGraphSmoke;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Classes, System.Variants, Winapi.ActiveX,
  Xml.XMLIntf, Xml.XMLDoc, Data.DB, Container, ExtendIntf, DeviceIntf,
  DataSetIntf, FileDataSet, XMLDataSet, CustomPlot, Plot.VirtualData, tools, Parser, FileCachImpl, IDataSets;
type
  TTestMeta = class(TInterfacedObject, IALLMetaData)
  public
    function Get: IXMLDocument;
    procedure Save;
  end;
  TTestMetaFactory = class(TInterfacedObject, IALLMetaDataFactory)
  public
    function Get(const Name: string): IALLMetaData; overload;
    function Get: IALLMetaData; overload;
  end;
  TTestScript = class(TInterfacedObject, IXMLScript)
  public
    function GetScriptRoot: IXMLNode;
    procedure SetScriptRoot(const Value: IXMLNode);
    function PropGetLines: TStrings;
    procedure PropSetLines(const Value: TStrings);
    function  GetErrorMsg: String;
    function  GetErrorPos: String;
    procedure AddXML(Aadr: Integer; const RnPath: string; TrRoot, RnRoot: IXMLNode;  Script: IXMLNode; const ScriptAtr: string; const RootPrefix: string = '');
    procedure ClearLines;
    function Compile: Boolean;
    function CallFunction(const Name: String; const Params: TArray<Variant>; Nres: Integer = 0): TArray<Variant>;
    procedure Execute(); overload;
    procedure Execute(const ExePath: string); overload;
    procedure Execute(const ExePath: string; adr: Integer); overload;
    procedure GetMetrStrings(var Values: TStrings; node: IXMLNode = nil);
    procedure SetMetr(node: IXMLNode; ExeSc: IXmlScript; ExecSetup: Boolean);
    procedure UpdateExecRunSetupMetr(node: IXMLNode;  adr: Integer; ExeSc: IXmlScript);
  end;
  TTestScriptFactory = class(TInterfacedObject, IXMLScriptFactory)
  public
    function GetScriptRoot: IXMLNode;
    function Get(AOwner: TComponent): IXMLScript;
    function ScriptExec(TrrData, Data: IXMLNode; const RootName, Name, Attr: string): Boolean;
  end;
  TProjectFiles = class(TInterfacedObject, IProjectDataFile)
  public
    function ConstructDataDir(Root: IXMLNode; NeedCreate: Boolean = True; const SubDir: string = ''): string;
    function ConstructDataFileName(Root: IXMLNode; const SubName: string = ''): string;
    function DataFileExists(Root: IXMLNode; const SubDir: string = ''; const SubName: string = ''): Boolean;
    procedure DataSectionDelete(Root: IXMLNode);
    procedure DeviceDataDelete(Dev: IDevice);
    procedure TmpFileNeedDelete(const Fname: string);
    procedure SaveLogData(Dev: IDevice; Adr: Integer; Data: IXMLInfo; Row: Pointer; RowLen: Integer);
    procedure SaveRamData(Dev: IDevice; Adr: Integer; Data: IXMLInfo; Row: Pointer; RowLen, CurAdr, CurKadr: Integer; CurTime: TDateTime);
    procedure SaveEnd(Data: IXMLInfo);
    function GetMetaDataOK: Boolean;
    procedure SetMetaDataOK(const Value: Boolean);
  end;
var
  Doc: IXMLDocument;
  Root, Section, N: IXMLNode;
  DS, MissingDS: IDataSet;
  XMLDS: TXMLDataSet;
  Reader: TLineVirtualDataReader;
  Wave: TWaveVirtualDataReader;
  Rec: TLineRecord;
  W: TWaveRecord;
  Stream: TFileStream;
  Raw: array[0..1] of Integer;
  Calc: array[0..3] of Single;
  Files: IProjectDataFile;
  Meta: IALLMetaData;
  MetaFactory: IALLMetaDataFactory;
  Script: IXMLScript;
  ScriptFactory: IXMLScriptFactory;
  ScriptCalls: Integer;
  Batch: TBytes;
  Cursor: Int64;
  Unused: Pointer;
  CallsBefore: Integer;
  ArrayMode: Boolean;
function TTestMeta.Get: IXMLDocument;
begin Result := Doc; end;
procedure TTestMeta.Save;
begin  end;
function TTestMetaFactory.Get(const Name: string): IALLMetaData;
begin Result := Meta; end;
function TTestMetaFactory.Get: IALLMetaData;
begin Result := Meta; end;
function TTestScript.GetScriptRoot: IXMLNode;
begin Result := nil; end;
procedure TTestScript.SetScriptRoot(const Value: IXMLNode);
begin  end;
function TTestScript.PropGetLines: TStrings;
begin Result := nil; end;
procedure TTestScript.PropSetLines(const Value: TStrings);
begin  end;
function TTestScript.GetErrorMsg: String;
begin Result := ''; end;
function TTestScript.GetErrorPos: String;
begin Result := ''; end;
procedure TTestScript.AddXML(Aadr: Integer; const RnPath: string; TrRoot, RnRoot: IXMLNode;  Script: IXMLNode; const ScriptAtr: string; const RootPrefix: string);
begin  end;
procedure TTestScript.ClearLines;
begin  end;
function TTestScript.Compile: Boolean;
begin Result := True; end;
function TTestScript.CallFunction(const Name: String; const Params: TArray<Variant>; Nres: Integer): TArray<Variant>;
begin Result := nil; end;
procedure TTestScript.Execute();
begin
  if ArrayMode then
  begin
    Inc(ScriptCalls);
    Section.ChildNodes['Image'].ChildNodes['CLC'].Attributes[AT_VALUE] :=
      '0.25 1.25 2.25 3.25 4.25 5.25 6.25 7.25 8.25 9.25 10.25 11.25 12.25 13.25 14.25 15.25';
    Section.ChildNodes['Tail'].ChildNodes['CLC'].Attributes[AT_VALUE] := 99;
    Exit;
  end;
  Inc(ScriptCalls); Section.ChildNodes['OnlyCalc'].ChildNodes['CLC'].Attributes[AT_VALUE] := Integer(Section.ChildNodes['Raw'].ChildNodes['DEV'].Attributes[AT_VALUE]) * 3; Section.ChildNodes['OtherCalc'].ChildNodes['CLC'].Attributes[AT_VALUE] := -42; end;
procedure TTestScript.Execute(const ExePath: string);
begin
  if ArrayMode then
  begin
    Inc(ScriptCalls);
    Section.ChildNodes['Image'].ChildNodes['CLC'].Attributes[AT_VALUE] :=
      '0.25 1.25 2.25 3.25 4.25 5.25 6.25 7.25 8.25 9.25 10.25 11.25 12.25 13.25 14.25 15.25';
    Section.ChildNodes['Tail'].ChildNodes['CLC'].Attributes[AT_VALUE] := 99;
    Exit;
  end;
  Inc(ScriptCalls); Section.ChildNodes['OnlyCalc'].ChildNodes['CLC'].Attributes[AT_VALUE] := Integer(Section.ChildNodes['Raw'].ChildNodes['DEV'].Attributes[AT_VALUE]) * 3; Section.ChildNodes['OtherCalc'].ChildNodes['CLC'].Attributes[AT_VALUE] := -42; end;
procedure TTestScript.Execute(const ExePath: string; adr: Integer);
begin
  if ArrayMode then
  begin
    Inc(ScriptCalls);
    Section.ChildNodes['Image'].ChildNodes['CLC'].Attributes[AT_VALUE] :=
      '0.25 1.25 2.25 3.25 4.25 5.25 6.25 7.25 8.25 9.25 10.25 11.25 12.25 13.25 14.25 15.25';
    Section.ChildNodes['Tail'].ChildNodes['CLC'].Attributes[AT_VALUE] := 99;
    Exit;
  end;
  Inc(ScriptCalls); Section.ChildNodes['OnlyCalc'].ChildNodes['CLC'].Attributes[AT_VALUE] := Integer(Section.ChildNodes['Raw'].ChildNodes['DEV'].Attributes[AT_VALUE]) * 3; Section.ChildNodes['OtherCalc'].ChildNodes['CLC'].Attributes[AT_VALUE] := -42; end;
procedure TTestScript.GetMetrStrings(var Values: TStrings; node: IXMLNode);
begin  end;
procedure TTestScript.SetMetr(node: IXMLNode; ExeSc: IXmlScript; ExecSetup: Boolean);
begin  end;
procedure TTestScript.UpdateExecRunSetupMetr(node: IXMLNode;  adr: Integer; ExeSc: IXmlScript);
begin  end;
function TTestScriptFactory.GetScriptRoot: IXMLNode;
begin Result := nil; end;
function TTestScriptFactory.Get(AOwner: TComponent): IXMLScript;
begin Result := Script; end;
function TTestScriptFactory.ScriptExec(TrrData, Data: IXMLNode; const RootName, Name, Attr: string): Boolean;
begin Result := True; end;
function TProjectFiles.ConstructDataDir(Root: IXMLNode; NeedCreate: Boolean; const SubDir: string): string;
begin Result := ExtractFilePath(ParamStr(0)); end;
function TProjectFiles.ConstructDataFileName(Root: IXMLNode; const SubName: string): string;
begin Result := 'smoke.DEV'; end;
function TProjectFiles.DataFileExists(Root: IXMLNode; const SubDir, SubName: string): Boolean;
begin Result := True; end;
procedure TProjectFiles.DataSectionDelete(Root: IXMLNode); begin end;
procedure TProjectFiles.DeviceDataDelete(Dev: IDevice); begin end;
procedure TProjectFiles.TmpFileNeedDelete(const Fname: string); begin end;
procedure TProjectFiles.SaveLogData(Dev: IDevice; Adr: Integer; Data: IXMLInfo; Row: Pointer; RowLen: Integer); begin end;
procedure TProjectFiles.SaveRamData(Dev: IDevice; Adr: Integer; Data: IXMLInfo; Row: Pointer; RowLen, CurAdr, CurKadr: Integer; CurTime: TDateTime); begin end;
procedure TProjectFiles.SaveEnd(Data: IXMLInfo); begin end;
function TProjectFiles.GetMetaDataOK: Boolean; begin Result := True; end;
procedure TProjectFiles.SetMetaDataOK(const Value: Boolean); begin end;
procedure Check(Value: Boolean; const Msg: string);
begin if not Value then raise Exception.Create(Msg); Writeln('PASS: ', Msg); end;

procedure TestCalculatedArray(ElementType, ElementSize: Integer);
var
  ArrayDS: IDataSet;
  D: TXMLDataSet;
  R: TWaveVirtualDataReader;
  WaveRec: TWaveRecord;
  Data: TBytes;
  ID: TGUID;
  FieldNode: IXMLNode;
  V: Single;
  RangeLo, RangeHi: Double;
begin
  ArrayMode := True;
  Section.ChildNodes.Clear;
  CreateGUID(ID);
  Section.Attributes[AT_FILE_NAME] := 'array-' + GUIDToString(ID) + '.DEV';
  FieldNode := Section.AddChild('Raw').AddChild('DEV');
  FieldNode.Attributes[AT_TIP] := varInteger;
  FieldNode.Attributes[AT_INDEX] := 0;
  FieldNode.Attributes[AT_VALUE] := 0;
  FieldNode := Section.AddChild('Image');
  FieldNode.Attributes[AT_ARRAY] := 16;
  FieldNode := FieldNode.AddChild('CLC');
  FieldNode.Attributes[AT_TIP] := ElementType;
  FieldNode.Attributes[AT_VALUE] := '';
  FieldNode := Section.AddChild('Tail').AddChild('CLC');
  FieldNode.Attributes[AT_TIP] := varSingle;
  FieldNode.Attributes[AT_VALUE] := 0;
  TXMLDataSet.CreateNew(Section, ArrayDS, True);
  D := TXMLDataSet(ArrayDS.DataSet);
  D.FileData.Write(SizeOf(Integer), @Raw[0], 0, False);
  D.Open;
  Check(D.CalcDataLen = 16 * ElementSize + SizeOf(Single), 'array storage length, type ' + ElementType.ToString);
  Check(D.FindFieldDef('Module.Tail.CLC').DataOffset = 16 * ElementSize, 'field after array offset');
  Check(D.CalcRecords(0, 1, Data) = 1, 'calculate all array elements');
  for var I := 0 to 15 do
  begin
    if ElementType = varSingle then V := PSingle(@Data[I * ElementSize])^
    else V := PDouble(@Data[I * ElementSize])^;
    if V <> I + 0.25 then raise Exception.Create('Fractional array value lost');
  end;
  Check(PSingle(@Data[16 * ElementSize])^ = 99, 'array does not overwrite next field');
  R := TWaveVirtualDataReader.Create;
  try
    R.SetWaveTransform(0.25, 2);
    SetVirtualParamNames('ID', 'Module.Image.CLC');
    Check(R.ReadRecord(D, 0, WaveRec) and (Length(WaveRec.X) = 16), 'array calculated on demand');
    for var I := 0 to 15 do
      if WaveRec.X[I] <> 2 * I + 1 then raise Exception.Create('Array rounded before scaling');
    D.ClcData.Write(Length(Data), @Data[0], 0, False);
    CallsBefore := ScriptCalls;
    Check(R.ReadRecord(D, 0, WaveRec) and (WaveRec.X[15] = 31), 'saved floating point array');
    Check(ScriptCalls = CallsBefore, 'saved array does not execute script');
    Check(R.GetValueRange(D, 'Module.Image.CLC', 0, 0, RangeLo, RangeHi) and
      (RangeLo = 0.25) and (RangeHi = 15.25), 'autoscale reads original fractional range');
    Check(R.GetRecordStatistics(D, 'Module.Image.CLC', 0, RangeLo, RangeHi) and
      (RangeLo = 7.75) and (RangeHi = 21.25), 'statistics preserve fractional values');
    for var I := 0 to 15 do
      if ElementType = varSingle then PSingle(@Data[I * ElementSize])^ := 1000.25
      else PDouble(@Data[I * ElementSize])^ := 1000.25;
    D.ClcData.Write(Length(Data), @Data[0], 0, False);
    Check(R.GetValueRange(D, 'Module.Image.CLC', 0, 0, RangeLo, RangeHi) and
      (RangeLo = 1000.25) and (RangeHi = 1000.25), 'autoscale constant range is not clipped to signed byte');
    Check(not R.GetValueRange(D, 'Module.Image.CLC', 2, 3, RangeLo, RangeHi),
      'autoscale empty range has no values');
    FillChar(Data[0], 16 * ElementSize, 0);
    if ElementType = varSingle then
    begin
      PSingle(@Data[0])^ := -2.5;
      PSingle(@Data[15 * ElementSize])^ := 3.5;
    end
    else
    begin
      PDouble(@Data[0])^ := -2.5;
      PDouble(@Data[15 * ElementSize])^ := 3.5;
    end;
    D.ClcData.Write(Length(Data), @Data[0], 0, False);
    Check(R.GetRecordStatistics(D, 'Module.Image.CLC', 0, RangeLo, RangeHi) and
      (RangeLo = 0.5) and (RangeHi = 9), 'statistics exclude zero sectors, include last sector');
    FillChar(Data[0], 16 * ElementSize, 0);
    D.ClcData.Write(Length(Data), @Data[0], 0, False);
    Check(not R.GetRecordStatistics(D, 'Module.Image.CLC', 0, RangeLo, RangeHi),
      'all zero sectors have no statistics');
    // Keep a second dataset and mapped CLC reader alive during recalculation.
    var OtherDS: IDataSet;
    TXMLDataSet.CreateNew(Section, OtherDS, True);
    Check(TXMLDataSet(OtherDS.DataSet).ClcData = D.ClcData,
      'calculation and graph share CLC handle');
    (TXMLDataSet(OtherDS.DataSet).ClcData as TFileData).Truncate;
    Check(D.ClcData.Size = 0, 'truncate succeeds with mapped graph file open');
    if ElementType = varSingle then PSingle(@Data[0])^ := 42.5
    else PDouble(@Data[0])^ := 42.5;
    TXMLDataSet(OtherDS.DataSet).ClcData.Write(Length(Data), @Data[0], 0, False);
    Check(R.GetRecordStatistics(D, 'Module.Image.CLC', 0, RangeLo, RangeHi) and
      (RangeLo = 42.5) and (RangeHi = 0), 'open graph reads recalculated CLC');
    OtherDS := nil;
  finally
    R.Free;
  end;
  ArrayDS := nil;
  ArrayMode := False;
end;

procedure TestParserArrayRecords;
var
  D: IXMLDocument;
  R, N: IXMLNode;
  Bindings: TArray<TParserData>;
  Values: array[0..2] of Single;
  Actual: TArray<Single>;
begin
  D := NewXMLDocument;
  R := D.AddChild('WRK');
  N := R.AddChild('Sectors');
  N.Attributes[AT_ARRAY] := 3;
  N := N.AddChild('DEV');
  N.Attributes[AT_TIP] := varSingle;
  N.Attributes[AT_INDEX] := 0;
  N.Attributes[AT_VALUE] := '99 99 99';
  Bindings := TPars.FindParserData(R, True);
  for var Frame := 1 to 2 do
  begin
    Values[0] := Frame + 0.25;
    Values[1] := Frame + 10.5;
    Values[2] := Frame + 20.75;
    TPars.SetData(Bindings, @Values[0], True);
    Actual := nil;
    SetLength(Actual, 3);
    TPars.FromVar(string(N.Attributes[AT_VALUE]), varSingle, 3, @Actual[0]);
    Check((Actual[0] = Values[0]) and (Actual[1] = Values[1]) and
      (Actual[2] = Values[2]), 'parser refreshes every sector for frame ' + Frame.ToString);
  end;
end;

procedure TestPaletteTemplates;
var
  G: TGraph;
  C: TGraphColmn;
  P: TWaveParam;
  Custom, Actual, Expected: TGamma;
  Saved: TGammaProp;
begin
  G := TGraph.Create(nil);
  try
    G.Frost;
    C := G.Columns.Add<TGraphColmn>;
    P := C.Params.Add<TWaveParam>;
    Custom := CreateWaveGamma(wsBi);
    Custom[0] := $12345678;
    P.Gamma := Custom;
    Saved := P.GammaStr;
    for var Style := wsPlotn to wsGray do
    begin
      P.WaveStyle := Style;
      Expected := CreateWaveGamma(Style);
      Actual := P.Gamma;
      Check(CompareMem(@Expected[Low(ShortInt)], @Actual[Low(ShortInt)], SizeOf(TGamma)),
        'palette template ' + Ord(Style).ToString);
      Check(P.GammaStr = Saved, 'template preserves serialized custom palette');
    end;
    P.WaveStyle := wsGamma;
    Actual := P.Gamma;
    Check(CompareMem(@Custom[Low(ShortInt)], @Actual[Low(ShortInt)], SizeOf(TGamma)),
      'return to custom palette');
    Expected := CreateWaveGamma(wsGray);
    Check((Cardinal(Expected[-128]) = $FF000000) and
      (Cardinal(Expected[127]) = $FFFFFFFF), 'gray palette endpoints');
  finally
    G.Free;
  end;
end;

begin
  CoInitialize(nil);
  try
    Files := TProjectFiles.Create;
    TRegister.AddType<TProjectFiles, IProjectDataFile>.AddInstance(Files);
    Raw[0] := 17; Raw[1] := 29;
    Calc[0] := 101.5; Calc[1] := -7.25;
    Calc[2] := 202.5; Calc[3] := -9.5;
    Stream := TFileStream.Create(ExtractFilePath(ParamStr(0))+'smoke.DEV', fmCreate);
    try Stream.WriteBuffer(Raw, SizeOf(Raw)); finally Stream.Free; end;
    Stream := TFileStream.Create(ExtractFilePath(ParamStr(0))+'smoke.CLC', fmCreate);
    try Stream.WriteBuffer(Calc, SizeOf(Calc)); finally Stream.Free; end;
    Doc := NewXMLDocument;
    Root := Doc.AddChild('DEVICES').AddChild('Device').AddChild('Module');
    Root.Attributes[AT_ADDR] := 1;
    Section := Root.AddChild('WRK');
    Section.Attributes[AT_FILE_NAME] := 'smoke.DEV';
    Section.Attributes[AT_SIZE] := SizeOf(Integer);
    N := Section.AddChild('Raw').AddChild('DEV');
    N.Attributes[AT_TIP] := varInteger; N.Attributes[AT_INDEX] := 0;
    N := Section.AddChild('OnlyCalc').AddChild('CLC');
    N.Attributes[AT_TIP] := varSingle; N.Attributes[AT_VALUE] := 0;
    N := Section.AddChild('OtherCalc').AddChild('CLC');
    N.Attributes[AT_TIP] := varSingle; N.Attributes[AT_VALUE] := 0;
    ScriptCalls := 0;
    Meta := TTestMeta.Create;
    MetaFactory := TTestMetaFactory.Create;
    TRegister.AddType<TTestMetaFactory, IALLMetaDataFactory>.AddInstance(MetaFactory);
    Script := TTestScript.Create;
    ScriptFactory := TTestScriptFactory.Create;
    TRegister.AddType<TTestScriptFactory, IXMLScriptFactory>.SingletonPriority(0).AddInstance(ScriptFactory);
    TXMLDataSet.CreateNew(Section, DS, True);
    XMLDS := TXMLDataSet(DS.DataSet);
    XMLDS.Open;
    var TableFactory := TDataSetFactory.CreateUser(TXMLDataSetDef.CreateUser(Section, True));
    var GraphFactory := TDataSetFactory.CreateUser(TXMLDataSetDef.CreateUser(Section, True));
    try
      var TableDS := TableFactory.DataSet;
      var GraphDS := GraphFactory.DataSetIntf.DataSet;
      TableDS.Open;
      GraphDS.Open;
      Check(TableDS <> GraphDS, 'table and graph own independent datasets');
      Check(TableFactory.DataSetIntf.DataSet = TableDS, 'factory retains its own dataset');
      Check(TXMLDataSet(TableDS).FileData = TXMLDataSet(GraphDS).FileData,
        'independent datasets share file access');
      TableDS.First;
      GraphDS.Last;
      Check((TableDS.RecNo = 1) and (GraphDS.RecNo = 2), 'graph navigation preserves table cursor');
      GraphDS.First;
      TableDS.Last;
      Check((TableDS.RecNo = 2) and (GraphDS.RecNo = 1), 'table navigation preserves graph cursor');
      TableDS.Close;
      Check(GraphDS.Active, 'closing table leaves graph dataset open');
    finally
      GraphFactory.Free;
      TableFactory.Free;
    end;
    Reader := TLineVirtualDataReader.Create;
    Wave := TWaveVirtualDataReader.Create;
    try
      SetVirtualParamNames('ID', 'Module.Raw.DEV');
      Check(Reader.ReadRecord(XMLDS, 0, Rec) and (Rec.X = 17), 'DEV unchanged');
      SetVirtualParamNames('ID', 'Module.OnlyCalc.CLC');
      Check(Reader.ReadRecord(XMLDS, 0, Rec) and (Rec.X = 101.5), 'CLC-only field, no matching DEV');
      Check(Reader.ReadRecord(XMLDS, 1, Rec) and (Rec.X = 202.5), 'CLC record stride differs from DEV');
      SetVirtualParamNames('Module.OtherCalc.CLC', 'Module.OnlyCalc.CLC');
      Check(Reader.ReadRecord(XMLDS, 1, Rec) and (Rec.Y = -9.5) and (Rec.X = 202.5), 'both coordinates calculated');
      SetVirtualParamNames('Module.OtherCalc.CLC', 'Module.Raw.DEV');
      Check(Reader.ReadRecord(XMLDS, 0, Rec) and (Rec.Y = -7.25) and (Rec.X = 17), 'mixed CLC and DEV');
      Reader.Invalidate;
      SetVirtualParamNames('ID', 'Module.OtherCalc.CLC');
      Check(Reader.ReadRecord(XMLDS, 1, Rec) and (Rec.X = -9.5), 'layout reset');
      Check(not Reader.ReadRecord(XMLDS, -1, Rec), 'negative record rejected');
      Check(not Reader.ReadRecord(XMLDS, 2, Rec), 'past-end record rejected');
      Wave.SetWaveTransform(0, 1);
      SetVirtualParamNames('ID', 'Module.OnlyCalc.CLC');
      Check(Wave.ReadRecord(XMLDS, 0, W) and (Length(W.X) = 1) and (W.X[0] = 102), 'wave uses CLC');
      Check(Wave.ReadRecord(XMLDS, 1, W) and (W.X[0] = 127), 'wave clipping retained');
      Check(ScriptCalls = 0, 'saved CLC does not execute script');
      // Add a third DEV record with no corresponding CLC record.
      Raw[0] := 43;
      XMLDS.FileData.Write(SizeOf(Integer), @Raw[0], -1, False);
      SetVirtualParamNames('ID', 'Module.OnlyCalc.CLC');
      Check(Reader.ReadRecord(XMLDS, 2, Rec) and (Rec.X = 129), 'partial CLC falls back to calculation');
      Check(ScriptCalls = 1, 'fallback script executed once');
      Check(Reader.ReadRecord(XMLDS, 0, Rec) and (Rec.X = 101.5), 'saved prefix still preferred');
      // Simulate a graph leaving the shared read cursor in the middle of DEV.
      XMLDS.FileData.Read(SizeOf(Integer), Unused, SizeOf(Integer));
      Cursor := XMLDS.FileData.Position;
      Check(XMLDS.CalcRecords(0, 2, Batch) = 2, 'batch starts at explicit first DEV record');
      Check((PSingle(@Batch[0])^ = 51) and (PSingle(@Batch[8])^ = 87), 'batch row alignment after graph read');
      Check(XMLDS.FileData.Position = Cursor, 'calculation preserves write cursor');
      XMLDS.FileData.Read(SizeOf(Integer), Unused, 0);
      Check(XMLDS.CalcRecords(2, 10, Batch) = 1, 'last batch stops at EOF');
      Check((Length(Batch) = 8) and (PSingle(@Batch[0])^ = 129), 'last batch contains only complete records');
      CallsBefore := ScriptCalls;
      Check(XMLDS.CalcRecords(0, 3, Batch,
        function: Boolean
        begin Result := ScriptCalls > CallsBefore; end) = 1, 'cancellation returns calculated rows only');
      Check(Length(Batch) = 8, 'cancellation does not write stale buffer tail');
      Check(XMLDS.CalcRecords(0, 3, Batch,
        function: Boolean
        begin Result := True; end) = 0, 'cancel before first record');
      Check(Length(Batch) = 0, 'cancelled empty batch has no output');
      Check(XMLDS.CalcRecords(3, 1, Batch) = 0, 'batch past EOF is empty');
      Section.Attributes[AT_FILE_NAME] := 'missing.DEV';
      Check(not FileExists(ExtractFilePath(ParamStr(0))+'missing.CLC'), 'missing CLC fixture');
      TXMLDataSet.CreateNew(Section, MissingDS, True);
      TXMLDataSet(MissingDS.DataSet).FileData.Write(SizeOf(Integer), @Raw[0], 0, False);
      MissingDS.DataSet.Open;
      Check(Reader.ReadRecord(MissingDS.DataSet, 0, Rec) and (Rec.X = 129), 'no CLC file calculates on demand');
      Check(not FileExists(ExtractFilePath(ParamStr(0))+'missing.CLC'), 'on-demand calculation does not create CLC');
      CallsBefore := ScriptCalls;
      Reader.Invalidate;
      Check(Reader.ReadRecord(MissingDS.DataSet, 0, Rec) and (Rec.X = 129),
        'redraw reads cached calculated frame');
      Check(Wave.ReadRecord(MissingDS.DataSet, 0, W), 'another reader shares calculated frame');
      Check(ScriptCalls = CallsBefore, 'redraw and second reader do not execute script');
      Raw[0] := 50;
      TXMLDataSet(MissingDS.DataSet).FileData.Write(SizeOf(Integer), @Raw[0], SizeOf(Integer), False);
      Check(Reader.ReadRecord(MissingDS.DataSet, 1, Rec) and (Rec.X = 150),
        'new live frame calculated');
      Check(Reader.ReadRecord(MissingDS.DataSet, 0, Rec) and (Rec.X = 129),
        'append preserves historical calculated frame');
      Check(ScriptCalls = CallsBefore + 1, 'append calculates only new frame');
      Raw[0] := 60;
      TXMLDataSet(MissingDS.DataSet).FileData.Write(SizeOf(Integer), @Raw[0], 0, False);
      Check(Reader.ReadRecord(MissingDS.DataSet, 0, Rec) and (Rec.X = 180),
        'modified source frame recalculated');
      Check(ScriptCalls = CallsBefore + 2, 'modified frame executes script once');
      MissingDS.DataSet.Close;
      MissingDS.DataSet.Open;
      Check(Reader.ReadRecord(MissingDS.DataSet, 0, Rec) and (Rec.X = 180),
        'reopened dataset calculates frame');
      Check(ScriptCalls = CallsBefore + 3, 'close clears calculated cache');

      MissingDS := nil;
    finally Wave.Free; Reader.Free; end;
    DS := nil;
    TestCalculatedArray(varSingle, SizeOf(Single));
    TestCalculatedArray(varDouble, SizeOf(Double));
    TestParserArrayRecords;
    TestPaletteTemplates;
    Writeln('All checks passed');
  except
    on E: Exception do begin Writeln(E.ClassName, ': ', E.Message); Halt(1); end;
  end;
end.
