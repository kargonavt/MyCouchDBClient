unit CouchDBUnit;

interface

uses
  Classes, SysUtils, Windows, StrUtils, System.JSON, httpsend;

type
  TObjType = (infoType, geoType);
  TCouchDB = class
    m_sServer: string;
    m_sBooksDBName: string;
    m_sGeoDBName: string;
    m_ssResponse: TStrings;
    m_nResultCode: Integer;
    m_sResultString: string;
    constructor Create(sServer, sBooksDB, sGeoDB: string);
    destructor Destroy; override;
    procedure DecodeResponse;
    function IsOK: Boolean;
    function AddDocument(sID, sPrefix: string; jsObject: TJSONObject): Boolean;
    function AddBookDocuments(objType: TObjType; jsDocs: TJSONObject): Boolean;
    function AddBookDocumentsDebug(objType: TObjType; jsDocs: TJSONObject): Boolean;
    function AddGeoObject(sID: string; jsObject: TJSONObject): Boolean;
    function GetBooks: Boolean;
    function GetChildren(sID: string; bCount: Boolean = False): Boolean;
    function RunQuery(sURL: string): Boolean;
    function UploadAttachment(sID, sRev, sFileName: string): Boolean;
    function DownloadAttachment(sID, sAttachmentName: string; sa: TStream): Boolean;
    function GetDocRevision(sID: string; var sRev: string): Boolean;
    function GetDocument(sID: string): Boolean;
    function GetAllBookObjects(objType: TObjType; sAdmNo: string; jlObjects: TJSONArray;
        bIncludeDocs: Boolean): Boolean;
    function GetBookObjects(objType: TObjType; ssIDs: TStrings; jlObjects: TJSONArray): Boolean;
    function GetAlphaObjects(sAdmNo: string; jlObjects: TJSONArray): Boolean;
    function GetBookFeatureCollection(sAdmNo: string; jsFeatureCollection: TJSONObject; var sError: string): Boolean;
    function DeleteBook(sAdmNo: string): Boolean;
    function Compact(bWait: Boolean): Boolean;
    function CreateNewBooksAndGeoDB(sBooksName, sGeoName, sFolder: string): Boolean;
    function GetBookTree(sAdmNo: string): Boolean;
  end;

function Translit(s: string): string;
function CreateCopyJS(js: TJSONValue; sName: string; sPrefix: string = ''): TJSONValue;
function GetAppDataFolder: string;
function GetDocumentsFolder: string;

implementation

function Translit(s: string): string;
const
  rus: string = ' абвгдеёжзийклмнопрстуфхцчшщьыъэюя°';
  lat: array[1..35] of string = ('_', 'a', 'b', 'v', 'g', 'd', 'e', 'yo', 'zh', 'z', 'i', 'y', 'k',
      'l', 'm', 'n', 'o', 'p', 'r', 's', 't', 'u', 'f', 'h', 'ts', 'ch', 'sh', 'shch',
      '''', 'y', '''', 'e', 'yu', 'ya', 'g');
var
  p, i, l: integer;
begin
  s := WideLowerCase(s);
  Result := '';
  l := Length(s);
  for i := 1 to l do begin
    p := Pos(s[i], rus);
    if p < 1 then
      Result := Result + s[i]
    else
      Result := Result + lat[p];
  end;
end;

function CreateCopyJS(js: TJSONValue; sName: string; sPrefix: string = ''): TJSONValue;
var
  _jsBase, jsClone: TJSONValue;
  _jsString: TJSONString;
  _jsSourceObject, _jsDestObject: TJSONObject;
  _jsSourceList, _jsDestList: TJSONArray;
  i : Integer;
  sChildName, sValue: string;
  dValue: System.Double;
  bStop: Boolean;
begin
  Result := nil;
  if js = nil then Exit;
  if (js is TJSONNumber) or (js is TJSONTrue) or (js is TJSONFalse) or (js is TJSONNull) then
    Result := TJSONValue(js.Clone)
  else if js is TJSONString then begin
    if sName = 'globalId' then
      Exit;
    sValue := (js as TJSONString).Value;
    if ((sName = 'my_owner') or (sName = 'ref') or (sName = 'rref')) and
        AnsiContainsStr(sValue, 'O/F/') then
      sValue := AnsiReplaceStr(sValue, 'O/F/', sPrefix);
    _jsString := TJSONString.Create(sValue);
    Result := _jsString;
  end
  else if js is TJSONObject then begin
    _jsSourceObject := js as TJSONObject;
    _jsDestObject := TJSONObject.Create;
    for i := 0 to _jsSourceObject.Count - 1 do begin
      sChildName := _jsSourceObject.Pairs[i].JsonString.Value;
      _jsBase := CreateCopyJS(_jsSourceObject.Values[sChildName], sChildName, sPrefix);
      if _jsBase <> nil then
        _jsDestObject.AddPair(sChildName, _jsBase);
    end;
    if _jsDestObject.Count = 0 then begin
      _jsDestObject.Free;
      _jsDestObject := nil;
    end;
    Result := _jsDestObject;
  end
  else if js is TJSONArray then begin
    _jsSourceList := js as TJSONArray;
    _jsDestList := TJSONArray.Create;
    for i := 0 to _jsSourceList.Count - 1 do
      _jsDestList.AddElement(CreateCopyJS(_jsSourceList.Items[i], '', sPrefix));
    if _jsDestList.Count = 0 then begin
      _jsDestList.Free;
      _jsDestList := nil;
    end;
    Result := _jsDestList;
  end;
end;

constructor TCouchDB.Create(sServer, sBooksDB, sGeoDB: string);
begin
  m_sServer := sServer;
  m_sBooksDBName := sBooksDB;
  m_sGeoDBName := sGeoDB;
  m_ssResponse := TStringList.Create;
  m_nResultCode := 0;
  m_sResultString := '';
end;

destructor TCouchDB.Destroy;
begin
  m_ssResponse.Free;
  m_sServer := '';
end;

procedure TCouchDB.DecodeResponse;
var
  i: Integer;
begin
  for i := 0 to m_ssResponse.Count - 1 do
    m_ssResponse[i] := UTF8ToString(m_ssResponse[i]);
end;

function TCouchDB.IsOK: Boolean;
var
  HTTP: THTTPSend;
  sRequest: string;
begin
  HTTP := THTTPSend.Create;
  try
    m_ssResponse.Clear;
    sRequest := m_sServer + '/';
    Result := HTTP.HTTPMethod('GET', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на GET-запрос %s',
          [sRequest]);
      Exit;
    end;
    if m_nResultCode <> 200 then begin
      m_sResultString := Format('При выполнении GET-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
      Exit;
    end;
    HTTP.Free;
    HTTP := THTTPSend.Create;
    sRequest := m_sServer + '/' + m_sBooksDBName;
    Result := HTTP.HTTPMethod('HEAD', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на HEAD-запрос %s',
          [sRequest]);
      Exit;
    end;
    if m_nResultCode <> 200 then begin
      m_sResultString := Format('При выполнении HEAD-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
      Exit;
    end;
    HTTP.Free;
    HTTP := THTTPSend.Create;
    sRequest := m_sServer + '/' + m_sGeoDBName;
    Result := HTTP.HTTPMethod('HEAD', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на HEAD-запрос %s', [sRequest]);
      Exit;
    end;
    if m_nResultCode <> 200 then begin
      m_sResultString := Format('При выполнении HEAD-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
      Exit;
    end;

    m_sResultString := HTTP.ResultString;
    m_ssResponse.LoadFromStream(HTTP.Document);
    DecodeResponse;
  finally
    HTTP.Free;
  end;
end;

function TCouchDB.RunQuery(sURL: string): Boolean;
var
  HTTP: THTTPSend;
  sRequest: string;
begin
  HTTP := THTTPSend.Create;
  try
    m_ssResponse.Clear;
    sRequest := m_sServer + sURL;
    Result := HTTP.HTTPMethod('GET', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на GET-запрос %s',
          [sRequest]);
      Exit;
    end;
    if m_nResultCode <> 200 then begin
      m_sResultString := Format('При выполнении GET-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
    end;
    m_ssResponse.LoadFromStream(HTTP.Document);
    DecodeResponse;
  finally
    HTTP.Free;
  end;
end;

function TCouchDB.GetDocument(sID: string): Boolean;
var
  HTTP: THTTPSend;
  sRequest: string;
begin
  Result := False;
  if sID = '' then
    Exit;
  HTTP := THTTPSend.Create;
  try
    m_ssResponse.Clear;
    sRequest := m_sServer + '/' + m_sBooksDBName + '/' + sID;
    Result := HTTP.HTTPMethod('GET', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на GET-запрос %s',
          [sRequest]);
      Exit;
    end;
    if m_nResultCode <> 200 then begin
      m_sResultString := Format('При выполнении GET-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
    end;
    m_ssResponse.LoadFromStream(HTTP.Document);
    DecodeResponse;
  finally
    HTTP.Free;
  end;
end;

function TCouchDB.GetDocRevision(sID: string; var sRev: string): Boolean;
var
  HTTP: THTTPSend;
  sRequest, sTag: string;
  i: Integer;
  ssWords: TStringList;
begin
  Result := False;
  if sID = '' then
    Exit;
  HTTP := THTTPSend.Create;
  ssWords := TStringList.Create;
  try
    m_ssResponse.Clear;
    sRequest := m_sServer + '/' + m_sBooksDBName + '/' + sID;
    Result := HTTP.HTTPMethod('HEAD', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на HEAD-запрос %s',
          [sRequest]);
      Exit;
    end;
    if m_nResultCode <> 200 then begin
      m_sResultString := Format('При выполнении HEAD-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
    end;
    for i := 0 to HTTP.Headers.Count - 1 do begin
      ssWords.Clear;
      ExtractStrings([':', ' '], [], PChar(HTTP.Headers[i]), ssWords);
      if ssWords.Count = 0 then
        Continue;
      sTag := ssWords[0];
      if sTag = 'ETag' then begin
        sRev := AnsiDequotedStr(ssWords[1], '"');
        Result := True;
        Exit;
      end;
    end;
  finally
    ssWords.Free;
    HTTP.Free;
  end;
end;

function TCouchDB.AddBookDocuments(objType: TObjType; jsDocs: TJSONObject): Boolean;
var
  sContent, sRequest, sDBName: string;
  HTTP: THTTPSend;
  ss: TStringStream;
  LBuffer: TBytes;
  LFileStream: TFileStream;
begin
  Result := False;
  if jsDocs = nil then
    Exit;
  sContent := jsDocs.ToString;
  if sContent = '' then
    Exit;

  HTTP := nil;
  try
//    sContent := sContent.Replace('\n', '\\n', [rfReplaceAll]);
//    sContent := sContent.Replace('\t', '\\t', [rfReplaceAll]);
    sContent := sContent.Replace('\b', '\\b', [rfReplaceAll]);
    sContent := sContent.Replace('\c', '\\c', [rfReplaceAll]);
    sContent := sContent.Replace('\e', '\\e', [rfReplaceAll]);
    sContent := sContent.Replace('\i', '\\i', [rfReplaceAll]);
    ss := TStringStream.Create(sContent);
    SetLength(LBuffer, ss.Size);
    ss.Read(LBuffer[0], Length(LBuffer));
    ss.Free;
    LBuffer := TEncoding.Convert(TEncoding.Default, TEncoding.UTF8, LBuffer, 0, Length(LBuffer));
    HTTP := THTTPSend.Create;
    HTTP.Document.Write(LBuffer, Length(LBuffer));
    SetLength(LBuffer, 0);

    if objType = infoType then
      sDBName := m_sBooksDBName
    else
      sDBName := m_sGeoDBName;
    sRequest := m_sServer + '/' + sDBName + '/_bulk_docs';
    HTTP.MimeType := 'application/json';
    Result := HTTP.HTTPMethod('POST', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на POST-запрос %s',
          [sRequest]);
      Exit;
    end;
    if m_nResultCode <> 201 then begin
      m_sResultString := Format('При выполнении POST-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
      Exit;
    end;
  finally
    HTTP.Free;
  end;
end;

function TCouchDB.AddBookDocumentsDebug(objType: TObjType; jsDocs: TJSONObject): Boolean;
var
  sContent, sRequest, sDBName: string;
  HTTP: THTTPSend;
  ss: TStringStream;
  LBuffer: TBytes;
  LFileStream: TFileStream;
  jlDocs: TJSONArray;
  jsDoc: TJSONObject;
  i: Integer;
  DestEncoding: TEncoding;
  sLogName: string;
  httpResult: Boolean;
begin
  Result := False;
  HTTP := nil;
  if jsDocs = nil then
    Exit;
  Result := True;
  if objType = infoType then
    sLogName := GetAppDataFolder + 'MyCouchDBClient\book.log'
  else
    sLogName := GetAppDataFolder + 'MyCouchDBClient\geo.log';
  LFileStream := TFileStream.Create(sLogName, fmCreate);
  jlDocs := jsDocs.Values['docs'] as TJSONArray;
  try
    for i := 0 to jlDocs.Count - 1 do begin
      jsDoc := jlDocs.Items[i] as TJSONObject;
      sContent := jsDoc.ToString;
      sContent := sContent.Replace('\n', '\\n', [rfReplaceAll]);
      sContent := sContent.Replace('\t', '\\t', [rfReplaceAll]);
      sContent := sContent.Replace('\b', '\\b', [rfReplaceAll]);
      sContent := sContent.Replace('\c', '\\c', [rfReplaceAll]);
      sContent := sContent.Replace('\e', '\\e', [rfReplaceAll]);
      sContent := sContent.Replace('\i', '\\i', [rfReplaceAll]);
      ss := TStringStream.Create(sContent);
      SetLength(LBuffer, ss.Size);
      ss.Read(LBuffer[0], Length(LBuffer));
      ss.Free;
      LBuffer := TEncoding.Convert(TEncoding.Default, TEncoding.UTF8, LBuffer, 0, Length(LBuffer));
      HTTP := THTTPSend.Create;
      HTTP.Document.Write(LBuffer, Length(LBuffer));
      SetLength(LBuffer, 0);
      if objType = infoType then
        sDBName := m_sBooksDBName
      else
        sDBName := m_sGeoDBName;
      sRequest := m_sServer + '/' + sDBName + '/' + jsDoc.Values['_id'].ToString;
      HTTP.MimeType := 'application/json';
      httpResult := HTTP.HTTPMethod('PUT', sRequest);
      m_nResultCode := HTTP.ResultCode;
      if not httpResult or (m_nResultCode <> 201) then begin
        if not httpResult then
          m_sResultString := Format('Сервер не ответил на PUT-запрос %s', [sRequest])
        else if m_nResultCode <> 201 then begin
          m_sResultString := Format('При выполнении PUT-запроса %s возникла ошибка %s', [sRequest, HTTP.ResultString]);
          httpResult := False;
        end;
        DestEncoding := TEncoding.Default;
        LBuffer := DestEncoding.GetBytes(m_sResultString + #10);
        LFileStream.Write(LBuffer, Length(LBuffer));
        SetLength(LBuffer, 0);
      end;
      HTTP.Free;
      HTTP := nil;
      Result := Result and httpResult;
    end;
    if not Result then
      m_sResultString := Format('При выполнении загрузки JSON возникли ошибки (см. %s)', [sLogName]);
  finally
    HTTP.Free;
  end;
end;

function TCouchDB.AddDocument(sID, sPrefix: string; jsObject: TJSONObject): Boolean;
var
  _id, sContent, sRequest: string;
  jsDocument: TJSONObject;
  HTTP: THTTPSend;
  ss: TStringStream;
begin
  Result := False;
  if (sID = '') or (jsObject = nil) then Exit;
  if AnsiContainsStr(sID, 'O/F/') then
    _id := AnsiReplaceStr(sID, 'O/F/', sPrefix)
  else
    _id := sID;
  jsDocument := CreateCopyJS(jsObject, '', sPrefix) as TJSONObject;
  sContent := jsDocument.ToString;
  ss := TStringStream.Create(sContent);
  HTTP := THTTPSend.Create;
  try
    HTTP.Document.CopyFrom(ss, 0);
//    sRequest := m_sServer + '/' + m_sBooksDBName + '/' + _id + '?batch=ok';
    sRequest := m_sServer + '/' + m_sBooksDBName + '/' + _id;
    Result := HTTP.HTTPMethod('PUT', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на PUT-запрос %s',
          [sRequest]);
      Exit;
    end;
    if (m_nResultCode <> 201) and (m_nResultCode <> 202) then begin
      m_sResultString := Format('При выполнении PUT-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
      Exit;
    end;
    m_ssResponse.Clear;
    m_ssResponse.LoadFromStream(HTTP.Document);
    DecodeResponse;
  finally
    HTTP.Free;
    ss.Free;
    jsDocument.Free;
  end;
end;

function TCouchDB.AddGeoObject(sID: string; jsObject: TJSONObject): Boolean;
var
  HTTP: THTTPSend;
  ss: TStringStream;
  sContent, sRequest: string;
begin
  Result := False;
  if (sID = '') or (jsObject = nil) then
    Exit;
  sContent := jsObject.ToString;
  ss := TStringStream.Create(sContent);
  HTTP := THTTPSend.Create;
  try
    HTTP.Document.CopyFrom(ss, 0);
    sRequest := m_sServer + '/' + m_sGeoDBName + '/' + sID + '?batch=ok';
    Result := HTTP.HTTPMethod('PUT', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на PUT-запрос %s',
          [sRequest]);
      Exit;
    end;
    if (m_nResultCode <> 201) and (m_nResultCode <> 202) then begin
      m_sResultString := Format('При выполнении PUT-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
      Exit;
    end;
    m_ssResponse.Clear;
    m_ssResponse.LoadFromStream(HTTP.Document);
    DecodeResponse;
  finally
    HTTP.Free;
    ss.Free;
  end;
end;

function TCouchDB.GetBooks: Boolean;
var
  HTTP: THTTPSend;
  sRequest: string;
begin
  HTTP := THTTPSend.Create;
  try
    m_ssResponse.Clear;
    sRequest := m_sServer + '/' + m_sBooksDBName + '/_design/books/_view/view-books?include_docs=true';
    Result := HTTP.HTTPMethod('GET', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на GET-запрос %s',
          [sRequest]);
      Exit;
    end;
    if m_nResultCode <> 200 then begin
      m_sResultString := Format('При выполнении GET-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
    end;
    m_ssResponse.LoadFromStream(HTTP.Document);
    DecodeResponse;
  finally
    HTTP.Free;
  end;
end;

function TCouchDB.GetBookTree(sAdmNo: string): Boolean;
var
  sRequest, sStartKey, sEndKey: string;
  HTTP: THTTPSend;
begin
  Result := False;
  if sAdmNo = '' then begin
    m_sResultString := 'TCouchDB.GetBookTree: не задан адмиральтейский номер книги';
    Exit;
  end;
  sStartKey := '["' + sAdmNo + '-00000000-0000-0000-0000-000000000000",1]';
  sEndKey := '["' + sAdmNo + '-FFFFFFFF-FFFF-FFFF-FFFF-FFFFFFFFFFFF",100000]';
  m_ssResponse.Clear;
  sRequest := m_sServer + '/' + m_sBooksDBName + '/_design/books/_view/view-children?startkey=' +
      sStartKey + '&endkey=' + sEndKey + '&include_docs=true&reduce=false';
  HTTP := THTTPSend.Create;
  try
    Result := HTTP.HTTPMethod('GET', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на GET-запрос %s',
          [sRequest]);
      Exit;
    end;
    if m_nResultCode <> 200 then begin
      m_sResultString := Format('При выполнении GET-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
    end;
    m_ssResponse.LoadFromStream(HTTP.Document);
    DecodeResponse;
  finally
    HTTP.Free;
  end;
end;

function TCouchDB.GetChildren(sID: string; bCount: Boolean = False): Boolean;
var
  sRequest, sStartKey, sEndKey: string;
  HTTP: THTTPSend;
begin
  Result := False;
  if sID = '' then Exit;
  sStartKey := '["' + sID + '",1]';
  sEndKey := '["' + sID + '",100000]';
  m_ssResponse.Clear;
  sRequest := m_sServer + '/' + m_sBooksDBName + '/_design/books/_view/view-children?startkey=' +
      sStartKey + '&endkey=' + sEndKey;
  if not bCount then
    sRequest := sRequest + '&include_docs=true&reduce=false';
  HTTP := THTTPSend.Create;
  try
    Result := HTTP.HTTPMethod('GET', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на GET-запрос %s',
          [sRequest]);
      Exit;
    end;
    if m_nResultCode <> 200 then begin
      m_sResultString := Format('При выполнении GET-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
    end;
    m_ssResponse.LoadFromStream(HTTP.Document);
    DecodeResponse;
  finally
    HTTP.Free;
  end;
end;

function TCouchDB.UploadAttachment(sID, sRev, sFileName: string): Boolean;
var
  HTTP: THTTPSend;
  sRequest: string;
  fs: TFileStream;
begin
  Result := False;
  if (sID = '') or (sFileName = '') then
    Exit;
  try
    fs := TFileStream.Create(sFileName, fmOpenRead	or fmShareDenyWrite);
  except
    on E: Exception do begin
      m_nResultCode := -1;
      m_sResultString := E.Message;
      Exit;
    end;
  end;
  HTTP := THTTPSend.Create;
  try
    HTTP.Document.CopyFrom(fs, 0);
    sRequest := m_sServer + '/' + m_sBooksDBName + '/' + sID + '/' + Translit(ExtractFileName(sFileName)) + '?rev=' + sRev;
    Result := HTTP.HTTPMethod('PUT', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на PUT-запрос %s',
          [sRequest]);
      Exit;
    end;
    if (m_nResultCode <> 201) and (m_nResultCode <> 202) then begin
      m_sResultString := Format('При выполнении PUT-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
    end;
    m_ssResponse.Clear;
    m_ssResponse.LoadFromStream(HTTP.Document);
    DecodeResponse;
  finally
    fs.Free;
    HTTP.Free;
  end;
end;

function TCouchDB.DownloadAttachment(sID, sAttachmentName: string; sa: TStream): Boolean;
var
  HTTP: THTTPSend;
  sRequest: string;
begin
  Result := False;
  if (sID = '') or (sAttachmentName = '') or (sa = nil) then
    Exit;
  HTTP := THTTPSend.Create;
  try
    sRequest := m_sServer + '/' + m_sBooksDBName + '/' + sID + '/' + Translit(sAttachmentName);
    Result := HTTP.HTTPMethod('GET', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на GET-запрос %s',
          [sRequest]);
      Exit;
    end;
    m_ssResponse.Clear;
    if m_nResultCode <> 200 then begin
      m_sResultString := Format('При выполнении GET-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
      Exit;
    end;
    sa.Position := 0;
    sa.CopyFrom(HTTP.Document, 0);
    sa.Position := 0;
  finally
    HTTP.Free;
  end;
end;

function GetAppDataFolder: string;
var
//  buffer: array[0..255] of Char;
  s: string;
begin
//  GetEnvironmentVariable('APPDATA', buffer, SizeOf(buffer));
//  s := buffer;
  s := GetEnvironmentVariable('APPDATA');
  if not AnsiEndsStr('\', s) then
    s := s + '\';
  Result := s;
end;

function GetDocumentsFolder: string;
var
  buffer: array[0..255] of Char;
  size: Cardinal;
begin
  size := SizeOf(buffer);
  GetUserName(buffer, size);
  Result := 'c:\users\' + buffer + '\Documents\';
end;

function TCouchDB.GetAlphaObjects(sAdmNo: string; jlObjects: TJSONArray): Boolean;
var
  HTTP: THTTPSend;
  sRequest, sStartKey, sEndKey: string;
  jsResponse, jsRow, jsDoc: TJSONObject;
  jlRows: TJSONArray;
  i, nSize, nBytesRead: Integer;
  buffer: TArray<System.Byte>;
begin
  Result := False;
  if (sAdmNo = '') or (jlObjects = nil) then
    Exit;
  HTTP := nil;
  jsResponse := nil;
  try
    sStartKey := '"' + sAdmNo + '-00000000-0000-0000-0000-000000000000"';
    sEndKey := '"' + sAdmNo + '-FFFFFFFF-FFFF-FFFF-FFFF-FFFFFFFFFFFF"';
    sRequest := m_sServer + '/' + m_sBooksDBName + '/_design/books/_view/view-alpha?startkey=' +
        sStartKey + '&endkey=' + sEndKey + '&include_docs=true';
    HTTP := THTTPSend.Create;
    Result := HTTP.HTTPMethod('GET', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на GET-запрос %s', [sRequest]);
      Exit;
    end;
    if m_nResultCode <> 200 then begin
      m_sResultString := Format('При выполнении GET-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
      Exit;
    end;
    m_ssResponse.Clear;
    nSize := HTTP.Document.Size;
    SetLength(buffer, nSize);
    nBytesRead := HTTP.Document.Read(buffer, nSize);
    if nBytesRead < nSize then begin
      m_sResultString := Format('Ошибка чтения из потока: прочитано %d байт из %d',
          [nBytesRead, nSize]);
      Result := False;
      Exit;
    end;
    jsResponse := TJSONObject.ParseJSONValue(buffer, 0) as TJSONObject;
    if jsResponse = nil then
      Exit;
    jlRows := jsResponse.Values['rows'] as TJSONArray;
    if (jlRows = nil) or (jlRows.Count = 0) then
      Exit;
    for i := 0 to jlRows.Count - 1 do begin
      jsRow := jlRows.Items[i] as TJSONObject;
      jsDoc := CreateCopyJS(jsRow.Values['doc'], '') as TJSONObject;
      jlObjects.Add(jsDoc);
    end;
    Result := True;
  finally
    SetLength(buffer, 0);
    jsResponse.Free;
    HTTP.Free;
  end;
end;

// Возвращает объекты книги (info или geo) по массиву идентификаторов объектов
function TCouchDB.GetBookObjects(objType: TObjType; ssIDs: TStrings; jlObjects: TJSONArray): Boolean;
const
  GEOIDS_MAX_COUNT = 100;
var
  HTTP: THTTPSend;
  sDBName, sRequest, sKeys, sID: string;
  jsResponse, jsRow, jsDoc: TJSONObject;
  jlRows: TJSONArray;
  i, nSize, nBytesRead: Integer;
  buffer: TArray<System.Byte>;
begin
  Result := False;
  if (ssIDs = nil) or (ssIDs.Count = 0) or (jlObjects = nil) then
    Exit;
  HTTP := nil;
  jsResponse := nil;
  if objType = infoType then
    sDBName := m_sBooksDBName
  else
    sDBName := m_sGeoDBName;
  try
    if ssIDs.Count > GEOIDS_MAX_COUNT then
      sRequest := m_sServer + '/' + sDBName + '/_all_docs?startkey="' + ssIDs[0] +
          '"&endkey="' + ssIDs[ssIDs.Count - 1] + '"&include_docs=true'
    else begin
      sKeys := '[';
      for i := 0 to ssIDs.Count - 1 do begin
        if i > 0 then
          sKeys := sKeys + ',';
        sKeys := sKeys + '"';
        sKeys := sKeys + ssIDs[i];
        sKeys := sKeys + '"';
      end;
      sKeys := sKeys + ']';
      sRequest := m_sServer + '/' + sDBName + '/_all_docs?keys=' + sKeys + '&include_docs=true';
    end;
    HTTP := THTTPSend.Create;
    Result := HTTP.HTTPMethod('GET', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на GET-запрос %s',
          [sRequest]);
      Exit;
    end;
    if m_nResultCode <> 200 then begin
      m_sResultString := Format('При выполнении GET-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
      Exit;
    end;
    m_ssResponse.Clear;
    nSize := HTTP.Document.Size;
    SetLength(buffer, nSize);
    nBytesRead := HTTP.Document.Read(buffer, nSize);
    if nBytesRead < nSize then begin
      m_sResultString := Format('Ошибка чтения из потока: прочитано %d байт из %d',
          [nBytesRead, nSize]);
      Result := False;
      Exit;
    end;
    jsResponse := TJSONObject.ParseJSONValue(buffer, 0) as TJSONObject;
    if jsResponse = nil then
      Exit;
    jlRows := jsResponse.Values['rows'] as TJSONArray;
    if (jlRows = nil) or (jlRows.Count = 0) then
      Exit;
    for i := 0 to jlRows.Count - 1 do begin
      jsRow := jlRows.Items[i] as TJSONObject;
      if jsRow.Values['id'] <> nil then begin
        sID := jsRow.Values['id'].Value;
        if ssIDs.IndexOf(sID) >= 0 then begin
          jsDoc := CreateCopyJS(jsRow.Values['doc'], '') as TJSONObject;
          jlObjects.Add(jsDoc);
        end;
      end;
    end;
    Result := True;
  finally
    SetLength(buffer, 0);
    jsResponse.Free;
    HTTP.Free;
  end;
end;

function TCouchDB.GetAllBookObjects(objType: TObjType; sAdmNo: string; jlObjects: TJSONArray;
    bIncludeDocs: Boolean): Boolean;
var
  HTTP: THTTPSend;
  sDBName, sRequest, sStartKey, sEndKey: string;
  jsResponse, jsRow, jsValue, jsDoc: TJSONObject;
  jlRows: TJSONArray;
  i, nSize, nBytesRead: Integer;
  buffer: TArray<System.Byte>;
  fs: TFileStream;
  sFileName: string;
  iTemp: Integer;
begin
  Result := False;
  if (sAdmNo = '') or (jlObjects = nil) then
    Exit;
  HTTP := nil;
  jsResponse := nil;
  if objType = infoType then
    sDBName := m_sBooksDBName
  else
    sDBName := m_sGeoDBName;
  try
    sStartKey := '"' + sAdmNo + '-00000000-0000-0000-0000-000000000000"';
    sEndKey := '"' + sAdmNo + '-FFFFFFFF-FFFF-FFFF-FFFF-FFFFFFFFFFFF"';
    sRequest := m_sServer + '/' + sDBName + '/_all_docs?startkey=' + sStartKey + '&endkey=' + sEndKey;
    if bIncludeDocs then
      sRequest := sRequest + '&include_docs=true';
    HTTP := THTTPSend.Create;
    Result := HTTP.HTTPMethod('GET', sRequest);
    m_nResultCode := HTTP.ResultCode;
    if not Result then begin
      m_sResultString := Format('Сервер не ответил на GET-запрос %s',
          [sRequest]);
      Exit;
    end;
    if m_nResultCode <> 200 then begin
      m_sResultString := Format('При выполнении GET-запроса %s возникла ошибка %s',
          [sRequest, HTTP.ResultString]);
      Result := False;
      Exit;
    end;
    m_ssResponse.Clear;
    nSize := HTTP.Document.Size;
    SetLength(buffer, nSize);
    nBytesRead := HTTP.Document.Read(buffer, nSize);
    if nBytesRead < nSize then begin
      m_sResultString := Format('Ошибка чтения из потока: прочитано %d байт из %d',
          [nBytesRead, nSize]);
      Result := False;
      Exit;
    end;
    if objType = infoType then
      sFileName := GetAppDataFolder + 'MyCouchDBClient\info.json'
    else
      sFileName := GetAppDataFolder + 'MyCouchDBClient\geo.json';
    fs := TFileStream.Create(sFileName, fmCreate or fmOpenWrite);
    fs.Write(buffer, nBytesRead);
    fs.Free;
    jsResponse := TJSONObject.ParseJSONValue(buffer, 0) as TJSONObject;
    if jsResponse = nil then
      Exit;
    if jsResponse.Values['total_rows'] is TJSONNumber then
      iTemp := (jsResponse.Values['total_rows'] as TJSONNumber).AsInt;
    jlRows := jsResponse.Values['rows'] as TJSONArray;
    if (jlRows = nil) or (jlRows.Count = 0) then
      Exit;
    for i := 0 to jlRows.Count - 1 do begin
      jsRow := jlRows.Items[i] as TJSONObject;
      if bIncludeDocs then
        jsDoc := CreateCopyJS(jsRow.Values['doc'], '') as TJSONObject
      else begin
        jsValue := jsRow.Values['value'] as TJSONObject;
        jsDoc := TJSONObject.Create;
        jsDoc.AddPair('_id', string(jsRow.Values['key'].Value));
        jsDoc.AddPair('_rev', string(jsValue.Values['rev'].Value));
      end;
      jlObjects.Add(jsDoc);
    end;
    Result := True;
  finally
    jsResponse.Free;
    HTTP.Free;
  end;
end;

function TCouchDB.GetBookFeatureCollection(sAdmNo: string;
    jsFeatureCollection: TJSONObject; var sError: string): Boolean;
var
  HTTP: THTTPSend;
  jsResponse: TJSONObject;
  jlFeatures, jlBBox: TJSONArray;
  bmin, bmax, lmin, lmax, b, l, dValue: Double;
  i, j, code: Integer;
  fLog: TextFile;
begin
  Result := False;
  if (sAdmNo = '') or (jsFeatureCollection = nil) then
    Exit;
  HTTP := nil;
  jsResponse := nil;
  jlFeatures := nil;
  try
    jlFeatures := TJSONArray.Create;
    if not GetAllBookObjects(geoType, sAdmNo, jlFeatures, True) then begin
      sError := Format('Ошибка при получении геообъектов пособия %s: %s', [sAdmNo, m_sResultString]);
      Exit;
    end;
    bmin := 90;
    bmax := -90;
    lmin := 180;
    lmax := -180;
    AssignFile(fLog, GetAppDataFolder + 'MyCouchDBClient\CouchDBClient2.log');
    Rewrite(fLog);
    for i := 0 to jlFeatures.Count - 1 do begin
      jlBBox := (jlFeatures.Items[i] as TJSONObject).Values['bbox'] as TJSONArray;
      if jlBBox = nil then
        Continue;
      WriteLn(fLog, Format('%d', [i]));
      Flush(fLog);
      for j := 0 to 3 do begin
        if jlBBox.Items[j] is TJSONNumber then
          dValue := (jlBBox.Items[j] as TJSONNumber).AsDouble
        else if jlBBox.Items[j] is TJSONString then begin
          Val(ReplaceStr(jlBBox.Items[j].Value, ',', '.'), dValue, code);
          if code <> 0 then begin
            sError := Format('Ошибка формата геообъекта пособия %s', [sAdmNo]);
            Exit;
          end;
        end
        else begin
          sError := Format('Ошибка формата геообъекта пособия %s', [sAdmNo]);
          Exit;
        end;
        if j mod 2 = 0 then
          l := dValue
        else begin
          b := dValue;
        end;
        if j = 1 then begin
          if l < lmin then
            lmin := l;
          if b < bmin then
            bmin := b;
        end
        else if j = 3 then begin
          if l > lmax then
            lmax := l;
          if b > bmax then
            bmax := b;
        end;
      end;
    end;
    CloseFile(fLog);
    if (bmin > bmax) or (lmin > lmax) then begin
      sError := Format('Отсутствуют геообъекты пособия %s', [sAdmNo]);
      Exit;
    end;
    jlBBox := TJSONArray.Create;
    jlBBox.Add(lmin);
    jlBBox.Add(bmin);
    jlBBox.Add(lmax);
    jlBBox.Add(bmax);
    jsFeatureCollection.AddPair('type', 'FeatureCollection');
    jsFeatureCollection.AddPair('name', sAdmNo);
    jsFeatureCollection.AddPair('features', jlFeatures);
    jsFeatureCollection.AddPair('bbox', jlBBox);
    Result := True;
  finally
    if not Result then
      jlFeatures.Free;
    jsResponse.Free;
    HTTP.Free;
  end;
end;

function TCouchDB.DeleteBook(sAdmNo: string): Boolean;
var
  HTTP: THTTPSend;
  sRequest, sContent: string;
  ss: TStringStream;
  jsResponse, jsDoc, jsRequest: TJSONObject;
  jlDocs: TJSONArray;
  i, iBase: Integer;
  dbNames: array[0..1] of string;
begin
  Result := False;
  if sAdmNo = '' then
    Exit;
  HTTP := nil;
  jsResponse := nil;
  jlDocs := nil;
  try
    dbNames[0] := m_sBooksDBName;
    dbNames[1] := m_sGeoDBName;
    for iBase := 0 to 1 do begin
      jlDocs := TJSONArray.Create;
      if not GetAllBookObjects(TObjType(iBase), sAdmNo, jlDocs, False) then
        Exit;
      if jlDocs.Count = 0 then begin
        jlDocs.Free;
        jlDocs := nil;
        Continue;
      end;
      for i := 0 to jlDocs.Count - 1 do begin
        jsDoc := jlDocs.Items[i] as TJSONObject;
        jsDoc.AddPair('_deleted', TJSONTrue.Create);
      end;
      jsRequest := TJSONObject.Create;
      jsRequest.AddPair('docs', jlDocs);
      jlDocs := nil;
      sContent := jsRequest.ToString;
      jsRequest.Free;
      ss := TStringStream.Create(sContent);
      HTTP := THTTPSend.Create;
      HTTP.Document.CopyFrom(ss, 0);
      ss.Free;
      sRequest := m_sServer + '/' + dbNames[iBase] + '/_bulk_docs';
//      HTTP.Headers.Add('Content-Type: application/json');
      HTTP.MimeType := 'application/json';
      Result := HTTP.HTTPMethod('POST', sRequest);
      m_nResultCode := HTTP.ResultCode;
      if not Result then begin
        m_sResultString := Format('Сервер не ответил на POST-запрос %s',
            [sRequest]);
        Exit;
      end;
      if m_nResultCode <> 201 then begin
        m_sResultString := Format('При выполнении POST-запроса %s возникла ошибка %s',
            [sRequest, HTTP.ResultString]);
        Result := False;
        Exit;
      end;
      HTTP.Free;
      HTTP := nil;
    end;
  finally
    jlDocs.Free;
    jsResponse.Free;
    HTTP.Free;
  end;
end;

function TCouchDB.Compact(bWait: Boolean): Boolean;
var
  HTTP: THTTPSend;
  sRequest: string;
  dbNames: array[0..1] of string;
  i, j: Integer;
  jsResponse: TJSONObject;
  nSize, nBytesRead: Integer;
  buffer: TArray<System.Byte>;
begin
  HTTP := nil;
  jsResponse := nil;
  try
    dbNames[0] := m_sBooksDBName;
    dbNames[1] := m_sGeoDBName;
    for i := 0 to 1 do begin
      sRequest := m_sServer + '/' + dbNames[i] + '/_compact';
      HTTP := THTTPSend.Create;
      HTTP.Headers.Add('Content-Type: application/json');
      Result := HTTP.HTTPMethod('POST', sRequest);
      m_nResultCode := HTTP.ResultCode;
      if not Result then begin
        m_sResultString := Format('Сервер не ответил на POST-запрос %s',
            [sRequest]);
        Exit;
      end;
      if m_nResultCode <> 202 then begin
        m_sResultString := Format('При выполнении POST-запроса %s возникла ошибка %s',
            [sRequest, HTTP.ResultString]);
        for j := 0 to HTTP.Headers.Count - 1 do begin
          m_sResultString := m_sResultString + #10;
          m_sResultString := m_sResultString + HTTP.Headers[j];
        end;
        Result := False;
        Exit;
      end;
      HTTP.Free;
      HTTP := nil;
      if bWait then begin
        sRequest := m_sServer + '/' + dbNames[i];
        while True do begin
          HTTP := THTTPSend.Create;
          Result := HTTP.HTTPMethod('GET', sRequest);
          m_nResultCode := HTTP.ResultCode;
          if not Result then begin
            m_sResultString := Format('Сервер не ответил на GET-запрос %s',
                [sRequest]);
            Exit;
          end;
          if m_nResultCode <> 200 then begin
            m_sResultString := Format('При выполнении GET-запроса %s возникла ошибка %s',
                [sRequest, HTTP.ResultString]);
            Result := False;
            Exit;
          end;
          m_ssResponse.Clear;
          nSize := HTTP.Document.Size;
          SetLength(buffer, nSize);
          nBytesRead := HTTP.Document.Read(buffer, nSize);
          if nBytesRead < nSize then begin
            m_sResultString := Format('Ошибка чтения из потока: прочитано %d байт из %d',
                [nBytesRead, nSize]);
            Result := False;
            Exit;
          end;
          HTTP.Free;
          HTTP := nil;
          jsResponse := TJSONObject.ParseJSONValue(buffer, 0) as TJSONObject;
          if jsResponse.Values['compact_running'] is TJSONTrue then
            Sleep(100)
          else
            System.Break;
        end;
      end;
    end;
  finally
    SetLength(buffer, 0);
    HTTP.Free;
    jsResponse.Free;
  end;
end;

function TCouchDB.CreateNewBooksAndGeoDB(sBooksName, sGeoName, sFolder: string): Boolean;
var
  HTTP: THTTPSend;
  sRequest, sFileName, sContent: string;
  dbNames, designFileNames, designDocIDs: array[0..1] of string;
  i, size: Integer;
  fs: TFileStream;
  buffer: TArray<System.Byte>;
  ss: TStringStream;
begin
  Result := False;
  if (sBooksName = '') or (sGeoName = '') then
    Exit;
  dbNames[0] := sBooksName;
  dbNames[1] := sGeoName;
  designFileNames[0] := 'design_books.json';
  designFileNames[1] := 'design_geo.json';
  designDocIDs[0] := '_design/books';
  designDocIDs[1] := '_design/geo';
  HTTP := nil;
  try
    for i := 0 to 1 do begin
      HTTP := THTTPSend.Create;
      m_ssResponse.Clear;
      sRequest := m_sServer + '/' + dbNames[i];
      Result := HTTP.HTTPMethod('PUT', sRequest);
      m_nResultCode := HTTP.ResultCode;
      if not Result then begin
        m_sResultString := Format('Сервер не ответил на PUT-запрос %s',
            [sRequest]);
        Exit;
      end;
      if (m_nResultCode <> 201) and (m_nResultCode <> 202) then begin
        m_sResultString := Format('При выполнении PUT-запроса %s возникла ошибка %s',
            [sRequest, HTTP.ResultString]);
        Result := False;
        Exit;
      end;
      HTTP.Free;
      HTTP := nil;
      sFileName := sFolder + designFileNames[i];
      if not FileExists(sFileName) then begin
        m_sResultString := Format('Файл %s не существует', [sFileName]);
        Exit;
      end;
      fs := TFileStream.Create(sFileName, fmOpenRead	or fmShareDenyWrite);
      size := fs.Seek(0, soFromEnd);
      SetLength(buffer, size);
      fs.Seek(0, soFromBeginning);
      fs.Read(buffer[0], size);
      fs.Free;
      HTTP := THTTPSend.Create;
      HTTP.Document.Write(buffer, size);
      sRequest := m_sServer + '/' + dbNames[i] + '/' + designDocIDs[i];
      Result := HTTP.HTTPMethod('PUT', sRequest);
      m_nResultCode := HTTP.ResultCode;
      if not Result then begin
        m_sResultString := Format('Сервер не ответил на PUT-запрос %s',
            [sRequest]);
        Exit;
      end;
      if (m_nResultCode <> 201) and (m_nResultCode <> 202) then begin
        m_sResultString := Format('При выполнении PUT-запроса %s возникла ошибка %s',
            [sRequest, HTTP.ResultString]);
        Result := False;
        Exit;
      end;
      m_ssResponse.Clear;
      m_ssResponse.LoadFromStream(HTTP.Document);
      DecodeResponse;
    end;
    Result := True;
  finally
    HTTP.Free;
  end;
end;

end.
