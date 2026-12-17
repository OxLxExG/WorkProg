unit Metrology.GkiImport;

interface

uses Xml.XMLIntf;

function IsGkiMetrology(const Node: IXMLNode): Boolean;
function GkiStructure(const Source: IXMLNode): IXMLNode;
procedure ImportGkiCoefficients(const Target, Source: IXMLNode);
function SameGkiCoefficients(const Target, Source: IXMLNode): Boolean;

implementation

uses System.SysUtils, System.Variants, Xml.XMLDoc;

const
  CoefficientNodes: array[0..3] of string = ('Poly', 'Lin', 'accel', 'magnit');

function IsGkiMetrology(const Node: IXMLNode): Boolean;
begin
  Result := Assigned(Node) and Node.HasAttribute('METR') and
    (VarToStr(Node.Attributes['METR']) = 'INKLGK5');
end;

function GkiStructure(const Source: IXMLNode): IXMLNode;
var
  Doc: IXMLDocument;
  Thermal: Boolean;
  Branch, Sensor, Matrix: IXMLNode;
  Name, SensorName, Attr: string;
  Row, Col: Integer;
begin
  Doc := NewXMLDocument;
  Result := Doc.AddChild(Source.NodeName);
  Thermal := Assigned(Source.ChildNodes.FindNode('Poly')) or
    Assigned(Source.ChildNodes.FindNode('Lin'));
  for Name in CoefficientNodes do
  begin
    // Thermal methods need only the coefficient branches present in the file.
    // Without a thermal branch, require the complete pair of matrix sensors.
    if not Thermal and ((Name = 'Poly') or (Name = 'Lin')) then Continue;
    if Thermal and not Assigned(Source.ChildNodes.FindNode(Name)) then Continue;
    Branch := Result.AddChild(Name);
    if (Name = 'Poly') or (Name = 'Lin') then
    begin
      if Name = 'Poly' then
        for Attr in ['TMin', 'TMax'] do Branch.Attributes[Attr] := ''
      else
        for Attr in ['NodeCount', 'CoefficientCount', 'AccScale', 'MagScale', 'Nodes'] do
          Branch.Attributes[Attr] := '';
      for SensorName in ['accel', 'magnit'] do
      begin
        Sensor := Branch.AddChild(SensorName);
        if Name = 'Poly' then Sensor.Attributes['Model'] := '';
        for Attr in ['X', 'Y', 'Z'] do Sensor.Attributes[Attr] := '';
      end;
    end
    else
    begin
      Matrix := Branch.AddChild('m3x4');
      for Row := 1 to 3 do
        for Col := 1 to 4 do
          Matrix.Attributes[Format('m%d%d', [Row, Col])] := '';
    end;
  end;
end;

procedure CopyTree(const Target, Source: IXMLNode);
var
  I: Integer;
  Child: IXMLNode;
begin
  for I := 0 to Source.AttributeNodes.Count - 1 do
    Target.Attributes[Source.AttributeNodes[I].NodeName] := Source.AttributeNodes[I].NodeValue;
  for I := 0 to Source.ChildNodes.Count - 1 do
  begin
    Child := Source.ChildNodes[I];
    if Child.NodeType = ntElement then CopyTree(Target.AddChild(Child.NodeName), Child);
  end;
end;

procedure ImportGkiCoefficients(const Target, Source: IXMLNode);
var
  Name: string;
  Node, Incoming: IXMLNode;
begin
  for Name in CoefficientNodes do
  begin
    Node := Target.ChildNodes.FindNode(Name);
    while Assigned(Node) do
    begin
      Target.ChildNodes.Remove(Node);
      Node := Target.ChildNodes.FindNode(Name);
    end;
    Incoming := Source.ChildNodes.FindNode(Name);
    if Assigned(Incoming) then CopyTree(Target.AddChild(Name), Incoming);
  end;
end;

function SameTree(const A, B: IXMLNode): Boolean;
var
  I: Integer;
  Attr, Child: IXMLNode;
begin
  if not Assigned(A) or not Assigned(B) then Exit(Assigned(A) = Assigned(B));
  if A.AttributeNodes.Count <> B.AttributeNodes.Count then Exit(False);
  for I := 0 to A.AttributeNodes.Count - 1 do
  begin
    Attr := A.AttributeNodes[I];
    if not B.HasAttribute(Attr.NodeName) then Exit(False);
    if Attr.NodeValue <> B.Attributes[Attr.NodeName] then Exit(False);
  end;
  if A.ChildNodes.Count <> B.ChildNodes.Count then Exit(False);
  for I := 0 to A.ChildNodes.Count - 1 do
  begin
    Child := A.ChildNodes[I];
    if not SameTree(Child, B.ChildNodes.FindNode(Child.NodeName)) then Exit(False);
  end;
  Result := True;
end;

function SameGkiCoefficients(const Target, Source: IXMLNode): Boolean;
var
  Name: string;
begin
  for Name in CoefficientNodes do
    if not SameTree(Target.ChildNodes.FindNode(Name), Source.ChildNodes.FindNode(Name)) then
      Exit(False);
  Result := True;
end;

end.
