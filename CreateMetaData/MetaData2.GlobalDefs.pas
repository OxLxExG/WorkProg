unit MetaData2.GlobalDefs;

interface

uses
  System.SysUtils, System.Classes, Xml.XMLDoc, Xml.XMLIntf;

  function GetDefaultConfigDefines(const ACurrentDir: string): TStrings;
  function ExtractProjectRoot(const AFilePath: string): string;

implementation



function ExtractProjectRoot(const AFilePath: string): string;
var
  PosPos: Integer;
const
  ExtensionMarker = '.X';
begin
  Result := '';

  // Ищем вхождение ".X" без привязки к регистру
  PosPos := Pos(ExtensionMarker, UpperCase(AFilePath));

  if PosPos > 0 then
  begin
    // Вырезаем строку от начала до конца подстроки ".X"
    Result := Copy(AFilePath, 1, PosPos + Length(ExtensionMarker) - 1);

    // На всякий случай нормализуем разделители путей (для Windows)
    Result := IncludeTrailingPathDelimiter(Result);
    // Убираем финальный слэш, чтобы получить чистый путь C:\Projects\MPLab\Cart.X
    Result := ExcludeTrailingPathDelimiter(Result);
    Writeln('Project path: ', Result);
  end;
end;

function GetDefaultConfigDefines(const ACurrentDir: string): TStrings;
var
  ProjXmlPath, PrivateXmlPath, PrivateProjXmlPath: string;
  PrivateXML, ProjXML, PrivateProjXml: IXMLDocument;
  OpenConfNode, ConfNode, ActiveConfNode, PropertyNode: IXMLNode;
  DefaultConfIdx: Integer;
  TargetConfName, MacroString: string;
  I, J: Integer;
begin
  Result := TStringList.Create;
  try
    // Настраиваем разделение строки макросов по точке с запятой
    Result.Delimiter := ';';
    Result.StrictDelimiter := True;

    // Формируем пути к файлам относительно переданной директории ACurrentDir
    PrivateXmlPath := IncludeTrailingPathDelimiter(ACurrentDir) + 'nbproject' + PathDelim + 'private' + PathDelim + 'private.xml';
    PrivateProjXmlPath := IncludeTrailingPathDelimiter(ACurrentDir) + 'nbproject' + PathDelim + 'private' + PathDelim + 'configurations.xml';
    ProjXmlPath    := IncludeTrailingPathDelimiter(ACurrentDir) + 'nbproject' + PathDelim + 'configurations.xml';

    TargetConfName := '';

    // Шаг 1: Проверяем private.xml на наличие активной в IDE конфигурации
    if FileExists(PrivateXmlPath) then
    begin
      PrivateXML := TXMLDocument.Create(nil);
      PrivateXML.LoadFromFile(PrivateXmlPath);
      if (PrivateXML.DocumentElement <> nil) then
      begin
        OpenConfNode := PrivateXML.DocumentElement.ChildNodes.FindNode('open-conf');
        if (OpenConfNode <> nil) and (OpenConfNode.Text <> '') then
          TargetConfName := OpenConfNode.Text;
      end;
    end;

    // Шаг 2: Если в private.xml пусто или файла нет, читаем configurations.xml
    if not FileExists(ProjXmlPath) then
      raise EFileNotFoundException.Create('Файл конфигурации MPLAB не найден: ' + ProjXmlPath);

    ProjXML := TXMLDocument.Create(nil);
    ProjXML.LoadFromFile(ProjXmlPath);

    if (ProjXML.DocumentElement = nil) then
      Exit;

    // Если конфигурация еще не определена, ищем индекс defaultConf
    if TargetConfName = '' then
    begin
      ConfNode := ProjXML.DocumentElement.ChildNodes.FindNode('defaultConf');
      if (ConfNode <> nil) and TryStrToInt(ConfNode.Text, DefaultConfIdx) then
      begin
        ConfNode := ProjXML.DocumentElement.ChildNodes.FindNode('confs');
        if (ConfNode <> nil) and (DefaultConfIdx >= 0) and (DefaultConfIdx < ConfNode.ChildNodes.Count) then
          TargetConfName := ConfNode.ChildNodes[DefaultConfIdx].Attributes['name'];
          Writeln('TargetConfName: ', TargetConfName);
      end;
    end;

    PrivateProjXml := TXMLDocument.Create(nil);
    PrivateProjXml.LoadFromFile(PrivateProjXmlPath);

    if (PrivateProjXml.DocumentElement = nil) then
      Exit;

    // Если конфигурация еще не определена, ищем индекс defaultConf
    if TargetConfName = '' then
    begin
      ConfNode := PrivateProjXml.DocumentElement.ChildNodes.FindNode('defaultConf');
      if (ConfNode <> nil) and TryStrToInt(ConfNode.Text, DefaultConfIdx) then
      begin
        ConfNode := ProjXML.DocumentElement.ChildNodes.FindNode('confs');
        if (ConfNode <> nil) and (DefaultConfIdx >= 0) and (DefaultConfIdx < ConfNode.ChildNodes.Count) then
          TargetConfName := ConfNode.ChildNodes[DefaultConfIdx].Attributes['name'];
          Writeln('TargetConfName: ', TargetConfName);
      end;
    end;

    if TargetConfName = '' then
    begin
      ConfNode := ProjXML.DocumentElement.ChildNodes.FindNode('defaultConf');
      if (ConfNode <> nil) and TryStrToInt(ConfNode.Text, DefaultConfIdx) then
      begin
        ConfNode := ProjXML.DocumentElement.ChildNodes.FindNode('confs');
        if (ConfNode <> nil) and (DefaultConfIdx >= 0) and (DefaultConfIdx < ConfNode.ChildNodes.Count) then
          TargetConfName := ConfNode.ChildNodes[DefaultConfIdx].Attributes['name'];
          Writeln('TargetConfName: ', TargetConfName);
      end;
    end;

    // Если defaultConf не задан, берем самую первую конфигурацию из списка
    if TargetConfName = '' then
    begin
      ConfNode := ProjXML.DocumentElement.ChildNodes.FindNode('confs');
      if (ConfNode <> nil) and (ConfNode.ChildNodes.Count > 0) then
        TargetConfName := ConfNode.ChildNodes[0].Attributes['name'];
    end;

    if TargetConfName = '' then
      Exit; // Конфигурации в проекте не найдены

    // Шаг 3: Извлекаем макросы для целевой конфигурации
    ConfNode := ProjXML.DocumentElement.ChildNodes.FindNode('confs');
    if ConfNode <> nil then
    begin
      for I := 0 to ConfNode.ChildNodes.Count - 1 do
      begin
        ActiveConfNode := ConfNode.ChildNodes[I];
        if SameText(ActiveConfNode.Attributes['name'], TargetConfName) then
        begin
          // Ищем свойства компилятора C++ (<AVR-CPP>)
          PropertyNode := ActiveConfNode.ChildNodes.FindNode('AVR-CPP');
          if PropertyNode <> nil then
          begin
            for J := 0 to PropertyNode.ChildNodes.Count - 1 do
            begin
              if SameText(PropertyNode.ChildNodes[J].Attributes['key'], 'preprocessor-macros') then
              begin
                MacroString := PropertyNode.ChildNodes[J].Attributes['value'];
                // Автоматически разбивает строку макросов в список TStrings
                Result.DelimitedText := MacroString;
                Break;
              end;
            end;
          end;
          Break; // Целевой профиль обработан
        end;
      end;
    end;
    Writeln('Project DEFS: ', Result.Text);
  except
    on E: Exception do
    begin
      // При ошибке очищаем результат, чтобы не возвращать мусор
      Result.Clear;
    end;
  end;
end;

end.
