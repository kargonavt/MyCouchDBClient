unit LoadBookOrMapFormUnit;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, StrUtils, SyncObjs, System.JSON, CouchDBUnit,
  S101CatalogueUnit, S101TypesUnit, ProgressFormUnit, System.UITypes, System.Contnrs;

type
  TWorkingThread = class;

  TLoadBookOrMapForm = class(TForm)
    btnLoad: TButton;
    btnSelectFile: TButton;
    edtFileName: TEdit;
    memoLog: TMemo;
    btnClearLog: TButton;
    btnClose: TButton;
    OpenDialog1: TOpenDialog;
    procedure btnSelectFileClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure btnCloseClick(Sender: TObject);
    procedure btnLoadClick(Sender: TObject);
    procedure btnClearLogClick(Sender: TObject);
  private
    procedure EnableButtons;
    function AddInfosToDB2(_jsPatch: TJSONObject; sBookCode, sAdmNo, sFileName: string; var sError: string): Boolean;
    function AddGeosToDB2(_jsPatch: TJSONObject; sAdmNo: string; var sError: string): Boolean;
    function OrderChains(jsPatch: TJSONObject): Boolean;
//    function AddDisplayValues(jsPatch: TJSONObject): Boolean;
    function AddDisplayValues2(jsPatch: TJSONObject): Boolean;
    function AddGeoRefsCount(jsPatch: TJSONObject; sBookCode: string): Boolean;
    procedure UpdateLog;
    function GetMainBookObject(jsPatch: TJSONObject): TJSONObject;
    function MainBookObjectExistsInDB(jsObject: TJSONObject): Boolean;
    function DeleteBookFromDB(sAdmNo: string; bCompress: Boolean = False): Boolean;
    function FillBBox(jsFeature: TJSONObject; keyDocPairs: TKeyDocPairs; var sError: string): Boolean;
    function GetBookItemsClasses: Boolean;
    function IsBookItem(jsObject: TJSONObject): Boolean;
    procedure UnshieldLinebreaks(jb: TJSONValue);
    function RunInWorkingThread(sFileName: string; var sError: string): Integer;
    function UpdateProgress(sMessage: string; iPos, iMax: Integer): Boolean;
  public
    m_couchDB: TCouchDB;
    m_catalogue: TS101Catalogue;
    m_jsDocStyles: TJSONObject;
    m_bAtLeastOneBookLoaded: Boolean;
    m_bookItemsClasses: TStringList;
    workingThread: TWorkingThread;
    function LoadJSON(sFileName: string; var sError: string): Boolean;
  end;

  TWorkingThread = class(TThread)
  public
    m_sFileName: string;
    m_sError: string;
    m_nTermStatus: Integer;
  public
    constructor Create(sFileName: string; bCreateSuspended: Boolean = False);
  protected
    procedure Execute; override;
  end;

var
  LoadBookOrMapForm: TLoadBookOrMapForm;

implementation

{$R *.dfm}

uses
  MyCouchDBClientFormUnit;

// --------------------- TWorkingThread ---------------------

constructor TWorkingThread.Create(sFileName: string; bCreateSuspended: Boolean = False);
begin
  inherited Create(bCreateSuspended);
  m_sFileName := sFileName;
  m_nTermStatus := TERM_STATUS_SUCCESS;
end;

procedure TWorkingThread.Execute;
begin
  LoadBookOrMapForm.LoadJSON(m_sFileName, m_sError);
  finishedEvent.SetEvent;
end;

// --------------------- TLoadBookOrMapForm ---------------------

function TLoadBookOrMapForm.RunInWorkingThread(sFileName: string; var sError: string): Integer;
begin
  try
    // Создадим и запустим рабочий поток
    suspendEvent.SetEvent;
    finishedEvent.ResetEvent;
    breakEvent.ResetEvent;
    workingThread := TWorkingThread.Create(sFileName);

    // Создадим и откроем в модальном режиме окно прогресса
    ProgressForm := TProgressForm.Create(Application);
    ProgressForm.ShowModal;
    ProgressForm.Release;

    // Сообщим, если что-то пошло не так, и выйдем
    if workingThread.m_nTermStatus = TERM_STATUS_ERROR then
      sError := workingThread.m_sError;
    Result := workingThread.m_nTermStatus;
  finally
    workingThread.Free;
    workingThread := nil;
  end;
end;

function TLoadBookOrMapForm.UpdateProgress(sMessage: string; iPos, iMax: Integer): Boolean;
var
  progress: TProgress;
begin
  Result := False;
  suspendEvent.WaitFor($FFFFFFFF);
  if breakEvent.WaitFor(0) = wrSignaled then begin
    if workingThread <> nil then
      workingThread.m_nTermStatus := TERM_STATUS_USERSTOP;
    Result := True;
    Exit;
  end;
  progress := TProgress(threadList.LockList[0]);
  progress.m_max := iMax;
  progress.m_pos := iPos;
  progress.m_Message := sMessage;
  threadList.UnlockList;
  memoLog.Lines.Add(TimeToStr(Time) + #9 + sMessage);
  memoLog.Perform(WM_VScroll, SB_BOTTOM, 0);
end;

procedure TLoadBookOrMapForm.btnSelectFileClick(Sender: TObject);
begin
  OpenDialog1.Filter := 'JSON-файлы (*.json)|*.json';
  OpenDialog1.Title := 'Выберите исходный JSON-файл';
  if not OpenDialog1.Execute then
    Exit;
  edtFileName.Text := OpenDialog1.FileName;
  EnableButtons;
end;

procedure TLoadBookOrMapForm.EnableButtons;
begin
  btnLoad.Enabled := (edtFileName.Text <> '') and FileExists(edtFileName.Text);
end;

procedure TLoadBookOrMapForm.FormCreate(Sender: TObject);
begin
  m_bookItemsClasses := TStringList.Create;
  m_bAtLeastOneBookLoaded := False;
  EnableButtons;
end;

procedure TLoadBookOrMapForm.btnCloseClick(Sender: TObject);
begin
  Close;
end;

procedure TLoadBookOrMapForm.btnLoadClick(Sender: TObject);
var
  sError, sBackgroundMapFile: string;
  //rc: Integer;
begin
{
  rc := RunInWorkingThread(OpenDialog1.FileName, sError);
  case rc of
    TERM_STATUS_USERSTOP: MessageDlg('Процесс преобразования прерван пользователем', mtWarning, [mbOK], 0);
    TERM_STATUS_ERROR: MessageDlg(sError, mtError, [mbOK], 0);
  end;
  if rc <> TERM_STATUS_SUCCESS then Exit;
}
  if not LoadJSON(OpenDialog1.FileName, sError) then begin
    MessageDlg(Format('При загрузке файла "%s" возникла ошибка "%s"', [OpenDialog1.FileName, sError]),
        mtError, [mbOK], 0);
    Exit;
  end;
  sBackgroundMapFile := string(OpenDialog1.FileName).Replace(ExtractFileExt(OpenDialog1.FileName), '_картоснова.dm');
  if FileExists(sBackgroundMapFile) then
    CopyFile(PWideChar(sBackgroundMapFile),
        PWideChar(GetAppDataFolder + 'MyCouchDBClient\' + ExtractFileName(sBackgroundMapFile)), FALSE);
  m_bAtLeastOneBookLoaded := True;
  MessageDlg(Format('Загрузка файла "%s" успешно завершена', [OpenDialog1.FileName]),
      mtInformation, [mbOK], 0);
end;

function TLoadBookOrMapForm.AddGeosToDB2(_jsPatch: TJSONObject; sAdmNo: string; var sError: string): Boolean;
var
  _jsObject, _jsAttributes, _jsPoint, _jsFeature, _jsProperties, _jsSpatial, _jsGeometry,
      _jsCurve, _jsDocs, _jsNoCoordFeature: TJSONObject;
  _jlFeatures, _jlFeatureAssociations, _jlGeometry, _jlCoordinates, _jlLineString,
      _jlInternalPoints, _jlRings, _jlPolygon, _jlBBox, _jlDocs, _jlNoCoordBBox: TJSONArray;
  sPrefix, sID, sCode, sGeoRef, sStartPointRef, sEndPointRef, sRingRef, _id: string;
  bmin, bmax, lmin, lmax, b, l: Double;
  i, j, k: Integer;
  item: TItem;
  featureOrInfoItem: TFeatureOrInfoItem;
  keyDocPairs: TKeyDocPairs;
begin
  Result := False;
  if (_jsPatch = nil) or (_jsPatch.Count = 0) then
    Exit;

  sPrefix := sAdmNo + '-';
  _jsDocs := TJSONObject.Create;
  _jlDocs := TJSONArray.Create;
  _jsDocs.AddPair('docs', _jlDocs);
  keyDocPairs := TKeyDocPairs.Create;
  if UpdateProgress('Формируем GeoJSON-представления геообъектов', 4, 6) then
    Exit;
  try
    for i := 0 to _jsPatch.Count - 1 do begin
      sID := _jsPatch.Pairs[i].JsonString.Value;
      if not AnsiStartsStr('O/F/', sID) then
        Continue;
      _id := AnsiReplaceStr(sID, 'O/F/', sPrefix);
      _jsObject := ((_jsPatch.Pairs[i].JsonValue as TJSONArray).Items[0]) as TJSONObject;
      sCode := _jsObject.Values['code'].Value;
      item := m_catalogue.items.GetItemByName(sCode);
      if (item = nil) or not (item is TFeatureOrInfoItem) then begin
        sError := Format('Объект %s в каталоге не найден или имеет неправильный тип', [sCode]);
        Exit;
      end;
      featureOrInfoItem := item as TFeatureOrInfoItem;
      if IsBookItem(_jsObject) then
        Continue;
      _jsFeature := TJSONObject.Create;
      _jsFeature.AddPair('type', 'Feature');
      _jsAttributes := _jsObject.Values['attributes'] as TJSONObject;
      if (_jsAttributes <> nil) and (_jsAttributes.Count > 0) then
        _jsProperties := CreateCopyJS(_jsAttributes, 'attributes', sPrefix) as TJSONObject
      else
        _jsProperties := TJSONObject.Create;
      _jsProperties.AddPair('guID', AnsiReplaceStr(sID, 'O/F/', ''));
      _jsProperties.AddPair('code', string(_jsObject.Values['code'].Value));
      _jlFeatureAssociations := _jsObject.Values['featureAssociations'] as TJSONArray;
      if (_jlFeatureAssociations <> nil) and (_jlFeatureAssociations.Count > 0) then
        _jsProperties.AddPair('featureAssociations', CreateCopyJS(_jlFeatureAssociations,
            'featureAssociations', sPrefix));
      _jsFeature.AddPair('properties', _jsProperties);
      _jlGeometry := _jsObject.Values['geometry'] as TJSONArray;
      if (_jlGeometry <> nil) and (_jlGeometry.Count > 0) then begin
        sGeoRef := (_jlGeometry.Items[0] as TJSONObject).Values['ref'].Value;
        if _jsPatch.Values[sGeoRef] <> nil then begin
          _jsSpatial := (_jsPatch.Values[sGeoRef] as TJSONArray).Items[0] as TJSONObject;
          _jsGeometry := TJSONObject.Create;
          bmin := 90;
          bmax := -90;
          lmin := 180;
          lmax := -180;
          if AnsiStartsStr('O/S/P/', sGeoRef) then begin
            _jsGeometry.AddPair('type', 'Point');
            _jlCoordinates := TJSONArray.Create;
            b := (_jsSpatial.Values['lat'] as TJSONNumber).AsDouble;
            l := (_jsSpatial.Values['lon'] as TJSONNumber).AsDouble;
            _jlCoordinates.Add(l);
            _jlCoordinates.Add(b);
            _jsGeometry.AddPair('coordinates', _jlCoordinates);
            bmin := b;
            bmax := b;
            lmin := l;
            lmax := l;
          end
          else if AnsiStartsStr('O/S/C/', sGeoRef) then begin
            _jsGeometry.AddPair('type', 'LineString');
            sStartPointRef := _jsSpatial.Values['startPoint'].Value;
            sEndPointRef := _jsSpatial.Values['endPoint'].Value;
            _jlLineString := TJSONArray.Create;
            _jlCoordinates := TJSONArray.Create;
            _jsPoint := (_jsPatch.Values[sStartPointRef] as TJSONArray).Items[0] as TJSONObject;
            _jlCoordinates.Add((_jsPoint.Values['lon'] as TJSONNumber).AsDouble);
            _jlCoordinates.Add((_jsPoint.Values['lat'] as TJSONNumber).AsDouble);
            _jlLineString.Add(_jlCoordinates);
            _jlInternalPoints := _jsSpatial.Values['internalPoints'] as TJSONArray;
            if _jlInternalPoints <> nil then
              for j := 0 to _jlInternalPoints.Count - 1 do begin
                _jsPoint := _jlInternalPoints.Items[j] as TJSONObject;
                _jlCoordinates := TJSONArray.Create;
                _jlCoordinates.Add((_jsPoint.Values['lon'] as TJSONNumber).AsDouble);
                _jlCoordinates.Add((_jsPoint.Values['lat'] as TJSONNumber).AsDouble);
                _jlLineString.Add(_jlCoordinates);
              end;
            _jlCoordinates := TJSONArray.Create;
            _jsPoint := (_jsPatch.Values[sEndPointRef] as TJSONArray).Items[0] as TJSONObject;
            _jlCoordinates.Add((_jsPoint.Values['lon'] as TJSONNumber).AsDouble);
            _jlCoordinates.Add((_jsPoint.Values['lat'] as TJSONNumber).AsDouble);
            _jlLineString.Add(_jlCoordinates);
            _jsGeometry.AddPair('coordinates', _jlLineString);
            for j := 0 to _jlLineString.Count - 1 do begin
              l := ((_jlLineString.Items[j] as TJSONArray).Items[0] as TJSONNumber).AsDouble;
              b := ((_jlLineString.Items[j] as TJSONArray).Items[1] as TJSONNumber).AsDouble;
              if b < bmin then
                bmin := b;
              if b > bmax then
                bmax := b;
              if l < lmin then
                lmin := l;
              if l > lmax then
                lmax := l;
            end;
          end
          else if AnsiStartsStr('O/S/S/', sGeoRef) then begin
            _jsGeometry.AddPair('type', 'Polygon');
            _jlRings := _jsSpatial.Values['rings'] as TJSONArray;
            if _jlRings <> nil then begin
              _jlPolygon := TJSONArray.Create;
              for j := 0 to _jlRings.Count - 1 do begin
                sRingRef := (_jlRings.Items[j] as TJSONObject).Values['ref'].Value;
                _jsCurve := (_jsPatch.Values[sRingRef] as TJSONArray).Items[0] as TJSONObject;
                sStartPointRef := _jsCurve.Values['startPoint'].Value;
                sEndPointRef := _jsCurve.Values['endPoint'].Value;
                _jlLineString := TJSONArray.Create;
                _jlCoordinates := TJSONArray.Create;
                _jsPoint := (_jsPatch.Values[sStartPointRef] as TJSONArray).Items[0] as TJSONObject;
                _jlCoordinates.Add((_jsPoint.Values['lon'] as TJSONNumber).AsDouble);
                _jlCoordinates.Add((_jsPoint.Values['lat'] as TJSONNumber).AsDouble);
                _jlLineString.Add(_jlCoordinates);
                _jlInternalPoints := _jsCurve.Values['internalPoints'] as TJSONArray;
                if _jlInternalPoints <> nil then
                  for k := 0 to _jlInternalPoints.Count - 1 do begin
                    _jsPoint := _jlInternalPoints.Items[k] as TJSONObject;
                    _jlCoordinates := TJSONArray.Create;
                    _jlCoordinates.Add((_jsPoint.Values['lon'] as TJSONNumber).AsDouble);
                    _jlCoordinates.Add((_jsPoint.Values['lat'] as TJSONNumber).AsDouble);
                    _jlLineString.Add(_jlCoordinates);
                  end;
                _jlCoordinates := TJSONArray.Create;
                _jsPoint := (_jsPatch.Values[sEndPointRef] as TJSONArray).Items[0] as TJSONObject;
                _jlCoordinates.Add((_jsPoint.Values['lon'] as TJSONNumber).AsDouble);
                _jlCoordinates.Add((_jsPoint.Values['lat'] as TJSONNumber).AsDouble);
                _jlLineString.Add(_jlCoordinates);
                _jlPolygon.Add(_jlLineString);
              end;
              _jsGeometry.AddPair('coordinates', _jlPolygon);
              for j := 0 to _jlPolygon.Count - 1 do begin
                _jlLineString := _jlPolygon.Items[j] as TJSONArray;
                for k := 0 to _jlLineString.Count - 1 do begin
                  l := ((_jlLineString.Items[k] as TJSONArray).Items[0] as TJSONNumber).AsDouble;
                  b := ((_jlLineString.Items[k] as TJSONArray).Items[1] as TJSONNumber).AsDouble;
                  if b < bmin then
                    bmin := b;
                  if b > bmax then
                    bmax := b;
                  if l < lmin then
                    lmin := l;
                  if l > lmax then
                    lmax := l;
                end;
              end;
            end;
          end;
          _jsFeature.AddPair('geometry', _jsGeometry);
          _jlBBox := TJSONArray.Create;
          _jlBBox.Add(lmin);
          _jlBBox.Add(bmin);
          _jlBBox.Add(lmax);
          _jlBBox.Add(bmax);
          _jsFeature.AddPair('bbox', _jlBBox);
          _jsFeature.AddPair('_id', _id);
          _jlDocs.Add(_jsFeature);
        end;
      end
      else begin
        _jsGeometry := TJSONObject.Create;
        if featureOrInfoItem is TFeatureItem then
          _jsGeometry.AddPair('type', 'NoCoordinates')
        else
          _jsGeometry.AddPair('type', 'Info');
        _jsFeature.AddPair('geometry', _jsGeometry);
        _jlBBox := TJSONArray.Create;
        _jsFeature.AddPair('bbox', _jlBBox);
        _jsFeature.AddPair('_id', _id);
        _jlDocs.Add(_jsFeature);
      end;
      keyDocPairs.Add(TKeyDocPair.Create(_id, _jsFeature));
    end;
    keyDocPairs.Sort(CompareDocKeys);

    for i := 0 to _jlDocs.Count - 1 do begin
      _jsFeature := _jlDocs.Items[i] as TJSONObject;
      if not FillBBox(_jsFeature, keyDocPairs, sError) and (sError <> '') then
        Exit;
    end;

    if UpdateProgress('Загружаем в базу GeoJSON-представления геообъектов', 5, 6) then
      Exit;
    if MyCouchDBClientForm.m_bDebug then
      Result := m_couchDB.AddBookDocumentsDebug(geoType, _jsDocs)
    else
      Result := m_couchDB.AddBookDocuments(geoType, _jsDocs);
    if not Result then
      sError := m_couchDB.m_sResultString;
  finally
    keyDocPairs.Free;
    _jsDocs.Free;
  end;
end;

function TLoadBookOrMapForm.FillBBox(jsFeature: TJSONObject;
    keyDocPairs: TKeyDocPairs; var sError: string): Boolean;
var
  jlBBox, jlFilledBBox, jlFeatureAssociations: TJSONArray;
  jsProperties, jsAssociation, jsFeatureWithBBox: TJSONObject;
  i, index: Integer;
  sRef: string;
  bmin, bmax, lmin, lmax, b, l: Double;
  bFilled: Boolean;
begin
  Result := False;
  if (jsFeature = nil) or (keyDocPairs = nil) or (keyDocPairs.Count = 0) then begin
    sError := 'Неверные параметры при вызове функции FillBBox';
    Exit;
  end;
  jlBBox := jsFeature.Values['bbox'] as TJSONArray;
  if jlBBox = nil then begin
    jlBBox := TJSONArray.Create;
    jsFeature.AddPair('bbox', jlBBox);
  end;
  if jlBBox.Count > 0 then begin
    Result := True;
    Exit;
  end;
  jsProperties := jsFeature.Values['properties'] as TJSONObject;
  if jsProperties = nil then begin
    sError := 'У объекта отсутствует поле properties';
    Exit;
  end;
  jlFeatureAssociations := jsProperties.Values['featureAssociations'] as TJSONArray;
  if (jlFeatureAssociations = nil) or (jlFeatureAssociations.Count = 0) then
    Exit;
  bmin := 90;
  bmax := -90;
  lmin := 180;
  lmax := -180;
  bFilled := False;
  for i := 0 to jlFeatureAssociations.Count - 1 do begin
    jsAssociation := jlFeatureAssociations.Items[i] as TJSONObject;
    if jsAssociation.Values['ref'] = nil then
      Continue;
    sRef := jsAssociation.Values['ref'].Value;
    if jsFeature.Values['_id'].Value = sRef then begin
      sError := Format('Объект %s ссылается на самого себя', [sRef]);
      Exit;
    end;
    index := keyDocPairs.GetIndexByKey(sRef);
    if index < 0 then
      Continue;
    jsFeatureWithBBox := (keyDocPairs[index] as TKeyDocPair).jsDoc;
    jlFilledBBox := jsFeatureWithBBox.Values['bbox'] as TJSONArray;
    if (jlFilledBBox = nil) or (jlFilledBBox.Count = 0) then
      Continue;
    if not FillBBox(jsFeatureWithBBox, keyDocPairs, sError) then
      Exit;
    l := (jlFilledBBox.Items[0] as TJSONNumber).AsDouble;
    b := (jlFilledBBox.Items[1] as TJSONNumber).AsDouble;
    if l < lmin then
      lmin := l;
    if b < bmin then
      bmin := b;
    l := (jlFilledBBox.Items[2] as TJSONNumber).AsDouble;
    b := (jlFilledBBox.Items[3] as TJSONNumber).AsDouble;
    if l > lmax then
      lmax := l;
    if b > bmax then
      bmax := b;
    bFilled := True;
  end;
  if bFilled then begin
    jlBBox.Add(lmin);
    jlBBox.Add(bmin);
    jlBBox.Add(lmax);
    jlBBox.Add(bmax);
  end;
  Result := bFilled;
end;

function TLoadBookOrMapForm.AddInfosToDB2(_jsPatch: TJSONObject; sBookCode, sAdmNo,
    sFileName: string; var sError: string): Boolean;
var
  _jsObject, _jsAttributes, _jsDoc, _jsDocs: TJSONObject;
  _jlDocs: TJSONArray;
  i: Integer;
  sID, sRev, sPrefix, sValue, sPicFile: string;
  bCouchDBResult: Boolean;
begin
  Result := False;
  if (_jsPatch = nil) or (_jsPatch.Count = 0) or (sFileName = '') then
    Exit;
  if UpdateProgress('Упорядочиваем цепочки связей между информационными объектами', 1, 6) then
    Exit;
  if not OrderChains(_jsPatch) then
    Exit;
/////////////////////////////////////////////
///  Kozlov 2025-07-18
///  UnshieldLinebreaks(_jsPatch);
///  if not AddDisplayValues(_jsPatch) then
/////////////////////////////////////////////
  if not AddDisplayValues2(_jsPatch) then
    Exit;
  if not AddGeoRefsCount(_jsPatch, sBookCode) then
    Exit;
  sPrefix := sAdmNo + '-';
  _jlDocs := TJSONArray.Create;
  for i := 0 to _jsPatch.Count - 1 do begin
    if not AnsiStartsStr('O/F/', _jsPatch.Pairs[i].JsonString.Value) then
      Continue;
    _jsObject := ((_jsPatch.Pairs[i].JsonValue as TJSONArray).Items[0]) as TJSONObject;
    if not IsBookItem(_jsObject) then
      Continue;
    sID := AnsiReplaceStr(_jsPatch.Pairs[i].JsonString.Value, 'O/F/', sPrefix);
    _jsDoc := CreateCopyJS(_jsObject, '', sPrefix) as TJSONObject;
    _jsDoc.AddPair('_id', sID);
    _jlDocs.Add(_jsDoc);
  end;
  _jsDocs := TJSONObject.Create;
  _jsDocs.AddPair('docs', _jlDocs);

  try
    if UpdateProgress('Добавляем в базу информационные объекты книги', 2, 6) then
      Exit;
    if MyCouchDBClientForm.m_bDebug then
      bCouchDBResult := m_couchDB.AddBookDocumentsDebug(infoType, _jsDocs)
    else
      bCouchDBResult := m_couchDB.AddBookDocuments(infoType, _jsDocs);
    if not bCouchDBResult then begin
      sError := m_couchDB.m_sResultString;
      Exit;
    end;
    if UpdateProgress('Добавляем в базу изображения', 3, 6) then
      Exit;
    for i := 0 to _jlDocs.Count -1 do begin
      _jsDoc := _jlDocs.Items[i] as TJSONObject;
      sID := _jsDoc.Values['_id'].Value;
      _jsAttributes := _jsDoc.Values['attributes'] as TJSONObject;
      if (_jsAttributes <> nil) and (_jsAttributes.Values['PICREP'] <> nil) then begin
        sValue := _jsAttributes.Values['PICREP'].Value;
//        if not AnsiEndsText('.jpg', sValue) then
        if ExtractFileExt(sValue) = '' then
          sValue := sValue + '.jpg';
        sPicFile := ExtractFilePath(sFileName) + sValue;
        if FileExists(sPicFile) then begin
          bCouchDBResult := m_couchDB.GetDocRevision(sID, sRev) and
              m_couchDB.UploadAttachment(sID, sRev, ExtractFilePath(sFileName) + sValue);
          if not bCouchDBResult then begin
            sError := m_couchDB.m_sResultString;
            Exit;
          end;
        end;
      end;
    end;
    Result := True;
  finally
    _jsDocs.Free;
  end;
end;

function TLoadBookOrMapForm.LoadJSON(sFileName: string; var sError: string): Boolean;
var
  fs: TFileStream;
  ms: TMemoryStream;
  size: Integer;
//  buffer, msBuffer: TArray<Byte>;
  buffer: TBytes;
  js, jsPatch, jsObject, jsAttributes: TJSONObject;
  sAdmNo, sBookCode: string;
  DestEncoding: TEncoding;
//  sContent, sContentTemp: string;
  sContentFrom, sContentTo, sContentPart, sControl: string;
//  aPos, aPosNew, len: Integer;
  aPos, aPosNew, aPosNew1, aPosNew2, len: Integer;
begin
  Result := False;
  if (sFileName = '') or not FileExists(sFileName)  then begin
    sError := 'Файл не существует';
    Exit;
  end;
  fs := TFileStream.Create(sFileName, fmOpenRead	or fmShareDenyWrite);
  size := fs.Seek(0, soFromEnd);
  SetLength(buffer, size);
  fs.Seek(0, soFromBeginning);
  fs.Read(buffer[0], size);
  fs.Free;
  DestEncoding := TEncoding.UTF8;
  sContentFrom := DestEncoding.GetString(buffer, 0, Length(buffer));
  SetLength(buffer, 0);
{
  ms := TMemoryStream.Create;
  aPos := 1;
  while True do begin
    aPosNew1 := PosEx('\n', sContentFrom, aPos);
    aPosNew2 := PosEx('\t', sContentFrom, aPos);
    if (aPosNew1 <> 0) and (aPosNew2 <> 0) then
      if aPosNew1 < aPosNew2 then begin
        aPosNew := aPosNew1;
        sControl := '\\n';
      end
      else begin
        aPosNew := aPosNew2;
        sControl := '\\t';
      end
    else
      if aPosNew1 = 0 then begin
        aPosNew := aPosNew2;
        sControl := '\\t';
      end
      else begin
        aPosNew := aPosNew1;
        sControl := '\\n';
      end;
    if aPosNew = 0 then
      System.Break;
    sContentPart := MidStr(sContentFrom, aPos, aPosNew - aPos);
    // Обрабатываем sContentPart и добавляем '\\n' или '\\t'
    buffer := DestEncoding.GetBytes(sContentPart);
    ms.Write(buffer, Length(buffer));
    SetLength(buffer, 0);
    buffer := DestEncoding.GetBytes(sControl);
    ms.Write(buffer, Length(buffer));
    SetLength(buffer, 0);
    aPos := aPosNew + 2;
  end;
  len := Length(sContentFrom);
  sContentPart := MidStr(sContentFrom, aPos, len - aPos + 1);
  // Обрабатываем sContentPart
  buffer := DestEncoding.GetBytes(sContentPart);
  ms.Write(buffer, Length(buffer));
  SetLength(buffer, 0);
  SetLength(buffer, ms.Size);
  ms.Seek(0, soBeginning);
  ms.Read(buffer[0], ms.Size);
  ms.Free;
  sContentTo := DestEncoding.GetString(buffer, 0, Length(buffer));
  SetLength(buffer, 0);
}
  sContentTo := sContentFrom.Replace('\n', '\\n', [rfReplaceAll]);
  sContentTo := sContentTo.Replace('\t', '\\t', [rfReplaceAll]);
  try
//    js := TJSONObject.ParseJSONValue(buffer, 0) as TJSONObject;
//    js := TJSONObject.ParseJSONValue(sContent) as TJSONObject;
    js := TJSONObject.ParseJSONValue(sContentTo) as TJSONObject;
  except
    on e: EJSONException do begin
      sError := e.Message;
      Exit;
    end
  end;
//  SetLength(buffer, 0);
  jsPatch := js.Values['patch'] as TJSONObject;
  try
    if jsPatch = nil then
      Exit;
    jsObject := GetMainBookObject(jsPatch);
    if jsObject = nil then begin
      sError := 'В JSON-файле не найден головной объект книги';
      Exit;
    end;
    sBookCode := jsObject.Values['code'].Value;
    if sBookCode = 'I_ReleasNM' then begin
      sAdmNo := '9956';
      (jsObject.Values['attributes'] as TJSONObject).AddPair('admNom', sAdmNo);
    end
    else begin
      jsAttributes := jsObject.Values['attributes'] as TJSONObject;
      if jsAttributes = nil then begin
        sError := Format('У объекта %s нет агрегатного свойства attributes', [sBookCode]);
        Exit;
      end;
      if jsAttributes.Values['admNom'] = nil then begin
        sError := Format('У объекта %s нет атрибута admNom', [sBookCode]);
        Exit;
      end;
      sAdmNo := jsAttributes.Values['admNom'].Value;
    end;
    if MainBookObjectExistsInDB(jsObject) then begin
      if MessageDlg(Format('Книга %s существует в БД. Заменить?', [sAdmNo]),
          mtInformation, [mbYes, mbNo], 0) = mrNo then begin
        sError := 'Пользователь отказался от замены книги';
        Exit;
      end;
      if not DeleteBookFromDB(sAdmNo) then begin
        sError := m_couchDB.m_sResultString;
        Exit;
      end;
    end;
//    if not GetBookItemsClasses then
//      Exit;
    if UpdateProgress('Начало загрузки РПП ' + sAdmNo, 0, 6) then
      Exit;
    if not AddInfosToDB2(jsPatch, sBookCode, sAdmNo, sFileName, sError) then
      Exit;

    Result := AddGeosToDB2(jsPatch, sAdmNo, sError);
    if Result then begin
      if UpdateProgress('Загрузка РПП ' + sAdmNo + ' завершена', 6, 6) then
        Exit;
    end;
  finally
    js.Free;
  end;
end;

function TLoadBookOrMapForm.OrderChains(jsPatch: TJSONObject): Boolean;
var
  jsObject, jsAssociation, jsFirst, jsFirstAssociation: TJSONObject;
  jsNext, jsNextAssociation: TJSONObject;
  jlAssociations, jlFirstAssociations, jlNextAssociations: TJSONArray;
  i, j, k, seqNumber: Integer;
  sRef, sOwner: string;
begin
  Result := False;
  if jsPatch = nil then Exit;
  for i := 0 to jsPatch.Count - 1 do begin
    jsObject := ((jsPatch.Pairs[i].JsonValue as TJSONArray).Items[0]) as TJSONObject;
    jlAssociations := jsObject.Values['featureAssociations'] as TJSONArray;
    if jlAssociations = nil then
      Continue;
    sOwner := jsPatch.Pairs[i].JsonString.Value;
    for j := 0 to jlAssociations.Count - 1 do begin
      jsAssociation := jlAssociations.Items[j] as TJSONObject;
      if not AnsiContainsStr(jsAssociation.Values['associationCode'].Value, '$first') and
          not AnsiContainsStr(jsAssociation.Values['associationCode'].Value, '$incl') then
        Continue;
      sRef := jsAssociation.Values['ref'].Value;
      jsFirst := ((jsPatch.Values[sRef] as TJSONArray).Items[0]) as TJSONObject;
      if jsFirst = nil then
        Continue;
      jsFirst.AddPair('my_owner', sOwner);
      jsFirst.AddPair('my_seqNumber', TJSONNumber.Create(1));
      jlFirstAssociations := jsFirst.Values['featureAssociations'] as TJSONArray;
      if jlFirstAssociations = nil then
        Continue;
      jsNext := nil;
      for k := 0 to jlFirstAssociations.Count - 1 do begin
        jsFirstAssociation := jlFirstAssociations.Items[k] as TJSONObject;
        if AnsiContainsStr(jsFirstAssociation.Values['associationCode'].Value, '$next') then begin
          sRef := jsFirstAssociation.Values['ref'].Value;
          if (jsPatch.Values[sRef] as TJSONArray <> nil) then begin
            jsNext := ((jsPatch.Values[sRef] as TJSONArray).Items[0]) as TJSONObject;
            System.Break;
          end;
        end;
      end;
      if jsNext = nil then
        Continue;
      seqNumber := 1;
      while jsNext <> nil do begin
        seqNumber := seqNumber + 1;
        jsNext.AddPair('my_seqNumber', TJSONNumber.Create(seqNumber));
        jsNext.AddPair('my_owner', sOwner);
        jlNextAssociations := jsNext.Values['featureAssociations'] as TJSONArray;
        jsNext := nil;
        if jlNextAssociations <> nil then
          for k := 0 to jlNextAssociations.Count - 1 do begin
            jsNextAssociation := jlNextAssociations.Items[k] as TJSONObject;
            if AnsiContainsStr(jsNextAssociation.Values['associationCode'].Value, '$next') then begin
              sRef := jsNextAssociation.Values['ref'].Value;
              jsNext := ((jsPatch.Values[sRef] as TJSONArray).Items[0]) as TJSONObject;
              System.Break;
            end;
          end;
      end;
    end;
  end;
  Result := True;
end;

function TLoadBookOrMapForm.AddGeoRefsCount(jsPatch: TJSONObject; sBookCode: string): Boolean;
var
  i, j, geoRefsCount, iConnection: Integer;
  jsObject, jsAssociation, jsGeoConnections, jsGeoConnection: TJSONObject;
  jlFeatureAssociations, jlBookConnections: TJSONArray;
  sCode, sGeoCode, sInfoCode, sAssociation, sAssocCode: string;
begin
  Result := False;
  if jsPatch = nil  then
    Exit;
  jsGeoConnections := m_jsDocStyles.Values['GeoConnections'] as TJSONObject;
  if jsGeoConnections <> nil then
    jlBookConnections := jsGeoConnections.Values[sBookCode] as TJSONArray
  else
    jlBookConnections := nil;
  Result := True;
  if jlBookConnections = nil then
    Exit;
  for i := 0 to jsPatch.Count - 1 do begin
    jsObject := ((jsPatch.Pairs[i].JsonValue as TJSONArray).Items[0]) as TJSONObject;
    if jsObject = nil then
      Exit;
    if not AnsiStartsStr('O/F/', jsPatch.Pairs[i].JsonString.Value) then
      Continue;
    sCode := jsObject.Values['code'].Value;
    for iConnection := 0 to jlBookConnections.Count - 1 do begin
      jsGeoConnection := jlBookConnections.Items[iConnection] as TJSONObject;
      sGeoCode := jsGeoConnection.Values['geo'].Value;
      if (sGeoCode <> '*') and (sCode <> sGeoCode) then
        Continue;
      jlFeatureAssociations := jsObject.Values['featureAssociations'] as TJSONArray;
      if (jlFeatureAssociations = nil) or (jlFeatureAssociations.Count = 0) then
        Continue;
      geoRefsCount := 0;
      for j := 0 to jlFeatureAssociations.Count - 1 do begin
        jsAssociation := jlFeatureAssociations.Items[j] as TJSONObject;
        if jsAssociation.Values['associationCode'] = nil then
          Continue;
        sAssociation := jsAssociation.Values['associationCode'].Value;
        sAssocCode := jsGeoConnection.Values['association'].Value;
        sInfoCode := jsGeoConnection.Values['info'].Value;
        if (sInfoCode <> '*') and not AnsiStartsStr(sInfoCode, sAssociation) then
          Continue;
        if AnsiEndsStr(sAssocCode, sAssociation) then
          geoRefsCount := geoRefsCount + 1;
      end;
      if geoRefsCount > 0 then
        jsObject.AddPair('geoRefsCount', TJSONNumber.Create(geoRefsCount));
    end;
  end;
end;

{
function TLoadBookOrMapForm.AddDisplayValues(jsPatch: TJSONObject): Boolean;
var
  i, j, _pos, code: Integer;
  jsAttributes, jsLS3Attributes, jsLS2, jsLS3, jsFeatureAssociation: TJSONObject;
  jbAttr: TJSONValue;
  jlFeatureAssociations, jlLS3: TJSONArray;
  sLightChar, sSpelNamRef, sNormTerm, sFuncAN, sDistance, sDisplayValue, sLastWord, sLastLetter: string;
  distance, maxDistance: Double;
  bFuncANUsed: Boolean;
  ssLines, ssWords: TStringList;
begin
  Result := False;
  if jsPatch = nil then Exit;
  for i := 0 to jsPatch.Count - 1 do begin
    jsLS2 := ((jsPatch.Pairs[i].JsonValue as TJSONArray).Items[0]) as TJSONObject;
    if (jsLS2.Values['code'] = nil) or (jsLS2.Values['code'].Value <> 'I_LS2') then
      Continue;
    jsAttributes := jsLS2.Values['attributes'] as TJSONObject;
    if jsAttributes = nil then
      Continue;
    sDisplayValue := '';
    sSpelNamRef := '';
    if jsAttributes.Values['spelNamRef'] <> nil then
      sSpelNamRef := jsAttributes.Values['spelNamRef'].Value
    else begin
      if jsAttributes.Values['txSNOnamRU'] <> nil then begin
        jbAttr := ((jsAttributes.Values['txSNOnamRU'] as TJSONArray).Items[0]
            as TJSONObject).Values['text_'];
        if jbAttr <> nil then
          sSpelNamRef := jbAttr.Value;
      end;
    end;
    sNormTerm := '';
    if jsAttributes.Values['txNomTerm'] <> nil then
      sNormTerm := jsAttributes.Values['txNomTerm'].Value;
    sFuncAN := '';
    if jsAttributes.Values['txFuncAN'] <> nil then
      sFuncAN := jsAttributes.Values['txFuncAN'].Value;
    bFuncANUsed := False;
    if (sNormTerm = 'плавучий маяк') or (sNormTerm = 'супербуй-маяк') then begin
      if sSpelNamRef <> '' then begin
        sDisplayValue := sDisplayValue + '\i';
        sDisplayValue := sDisplayValue + AnsiUpperCase(sSpelNamRef);
        sDisplayValue := sDisplayValue + '\i-';
      end;
    end
    else if (sNormTerm = 'светящий буй') or (sNormTerm = 'плавучий огонь') then begin
      sDisplayValue := sDisplayValue + '\i';
      if sSpelNamRef <> '' then begin
        sDisplayValue := sDisplayValue + sSpelNamRef;
        sDisplayValue := sDisplayValue + '\i-';
      end
      else if sFuncAN <> '' then begin
        _pos := PosEx(#10, sFuncAN, 1);
        if _pos > 0 then
          sDisplayValue := sDisplayValue + LeftStr(sFuncAN, _pos - 1) + '\i-' +
              MidStr(sFuncAN, _pos, Length(sFuncAN) - _pos + 1)
        else
          sDisplayValue := sDisplayValue + sFuncAN + '\i-';
        bFuncANUsed := True;
      end
      else begin
        sDisplayValue := sDisplayValue + AnsiUpperCase(sNormTerm[1]) + MidStr(sNormTerm, 2, Length(sNormTerm) - 1);
        sDisplayValue := sDisplayValue + '\i-';
      end;
    end
    else if (sNormTerm = 'знак') or (sNormTerm = 'буй') or (sNormTerm = 'звукосигнальная установка') then begin
      if sSpelNamRef <> '' then
        sDisplayValue := sDisplayValue + sSpelNamRef
      else if sFuncAN <> '' then begin
        sDisplayValue := sDisplayValue + sFuncAN;
        bFuncANUsed := True;
      end
      else
        sDisplayValue := sDisplayValue + AnsiUpperCase(sNormTerm[1]) + MidStr(sNormTerm, 2, Length(sNormTerm) - 1);
    end
    else begin
///////////////////////////////////////////////////////////////////////
//      jsLS3 := ((jsPatch.ValuesByIndex[i + 1] as TJSONArray).Items[0]) as TJSONObject;
//      if (jsLS3.Values['code'] = nil) or (jsLS3.Values['code'].Value <> 'I_LS3') then
//        Continue;
      jsLS3 := nil;
      jlFeatureAssociations := jsLS2.Values['featureAssociations'] as TJSONArray;
      for j := 0 to jlFeatureAssociations.Count - 1 do begin
        jsFeatureAssociation := jlFeatureAssociations.Items[j] as TJSONObject;
        if jsFeatureAssociation.Values['associationCode'].Value = 'I_LS3$next' then begin
          jlLS3 := jsPatch.Values[jsFeatureAssociation.Values['ref'].Value] as TJSONArray;
          if jlLS3 <> nil then begin
            jsLS3 := jlLS3.Items[0] as TJSONObject;
            System.Break;
          end;
        end;
      end;
      if jsLS3 = nil then
        Continue;
///////////////////////////////////////////////////////////////////////
      jsLS3Attributes := jsLS3.Values['attributes'] as TJSONObject;
      if jsLS3Attributes <> nil then begin
        if jsLS3Attributes.Values['txLightChar'] <> nil then begin
          sLightChar := Trim(jsLS3Attributes.Values['txLightChar'].Value);
          ssLines := TStringList.Create;
          ssWords := TStringList.Create;
          ExtractStrings([], [], PWideChar(sLightChar), ssLines);
          maxDistance := 0;
          for j := 0 to ssLines.Count - 1 do begin
            ExtractStrings([' '], [], PWideChar(sLightChar), ssWords);
            sLastWord := ssWords[ssWords.Count - 1];
            sDistance := LeftStr(sLastWord, Length(sLastWord) - 1);
            Val(sDistance, distance, code);
            sLastLetter := sLastWord[Length(sLastWord)];
            if (code = 0) and ((sLastLetter = 'M') or (sLastLetter = 'М')) then
              if distance > maxDistance then
                maxDistance := distance;
          end;
          if maxDistance >= 15 then begin
            sDisplayValue := sDisplayValue + '\b';
            sDisplayValue := sDisplayValue + AnsiUpperCase(sSpelNamRef);
            sDisplayValue := sDisplayValue + '\b-';
          end
          else begin
            sDisplayValue := sDisplayValue + '\b';
            sDisplayValue := sDisplayValue + sSpelNamRef;
            sDisplayValue := sDisplayValue + '\b-';
          end;
        end;
      end;
    end;
    if jsAttributes.Values['txNamEN'] <> nil then begin
      sDisplayValue := sDisplayValue + #10;
      sDisplayValue := sDisplayValue + '\i';
      sDisplayValue := sDisplayValue + jsAttributes.Values['txNamEN'].Value;
      sDisplayValue := sDisplayValue + '\i-';
    end;
    if not bFuncANUsed and (jsAttributes.Values['txFuncAN'] <> nil) then begin
      sDisplayValue := sDisplayValue + #10;
      sDisplayValue := sDisplayValue + jsAttributes.Values['txFuncAN'].Value;
    end;
    if jsAttributes.Values['txPlcm'] <> nil then begin
      sDisplayValue := sDisplayValue + #10;
      sDisplayValue := sDisplayValue + jsAttributes.Values['txPlcm'].Value;
    end;
    jsAttributes.AddPair('displayValue', sDisplayValue);
  end;
  Result := True;
end;
}

function TLoadBookOrMapForm.AddDisplayValues2(jsPatch: TJSONObject): Boolean;
var
  i, j, _pos, code: Integer;
  jsAttributes, jsLS3Attributes, jsLS2, jsLS3, jsFeatureAssociation: TJSONObject;
  jbAttr: TJSONValue;
  jlFeatureAssociations, jlLS3: TJSONArray;
  sLightChar, sSpelNamRef, sNormTerm, sFuncAN, sDistance, sDisplayValue, sLastWord, sLastLetter: string;
  distance, maxDistance: Double;
  bFuncANUsed: Boolean;
  ssLines, ssWords: TStringList;
begin
  Result := False;
  if jsPatch = nil then Exit;
  for i := 0 to jsPatch.Count - 1 do begin
    jsLS2 := ((jsPatch.Pairs[i].JsonValue as TJSONArray).Items[0]) as TJSONObject;
    if (jsLS2.Values['code'] = nil) or (jsLS2.Values['code'].Value <> 'I_LS2') then
      Continue;
    jsAttributes := jsLS2.Values['attributes'] as TJSONObject;
    if jsAttributes = nil then
      Continue;
    sDisplayValue := '';
    sSpelNamRef := '';
    if jsAttributes.Values['spelNamRef'] <> nil then
      sSpelNamRef := jsAttributes.Values['spelNamRef'].Value
    else begin
      if jsAttributes.Values['txSNOnamRU'] <> nil then begin
        jbAttr := ((jsAttributes.Values['txSNOnamRU'] as TJSONArray).Items[0]
            as TJSONObject).Values['text_'];
        if jbAttr <> nil then
          sSpelNamRef := jbAttr.Value;
      end;
    end;
    sNormTerm := '';
    if jsAttributes.Values['txNomTerm'] <> nil then
      sNormTerm := jsAttributes.Values['txNomTerm'].Value;
    sFuncAN := '';
    if jsAttributes.Values['txFuncAN'] <> nil then
      sFuncAN := jsAttributes.Values['txFuncAN'].Value;
    bFuncANUsed := False;
    if (sNormTerm = 'плавучий маяк') or (sNormTerm = 'супербуй-маяк') then begin
      if sSpelNamRef <> '' then begin
        sDisplayValue := sDisplayValue + '\i';
        sDisplayValue := sDisplayValue + AnsiUpperCase(sSpelNamRef);
        sDisplayValue := sDisplayValue + '\i-';
      end;
    end
    else if (sNormTerm = 'светящий буй') or (sNormTerm = 'плавучий огонь') then begin
      sDisplayValue := sDisplayValue + '\i';
      if sSpelNamRef <> '' then begin
        sDisplayValue := sDisplayValue + sSpelNamRef;
        sDisplayValue := sDisplayValue + '\i-';
      end
      else if sFuncAN <> '' then begin
        _pos := PosEx('\n', sFuncAN, 1);
        if _pos > 0 then
          sDisplayValue := sDisplayValue + LeftStr(sFuncAN, _pos - 1) + '\i-' +
              MidStr(sFuncAN, _pos, Length(sFuncAN) - _pos + 1)
        else
          sDisplayValue := sDisplayValue + sFuncAN + '\i-';
        bFuncANUsed := True;
      end
      else begin
        sDisplayValue := sDisplayValue + AnsiUpperCase(sNormTerm[1]) + MidStr(sNormTerm, 2, Length(sNormTerm) - 1);
        sDisplayValue := sDisplayValue + '\i-';
      end;
    end
    else if (sNormTerm = 'знак') or (sNormTerm = 'буй') or (sNormTerm = 'звукосигнальная установка') then begin
      if sSpelNamRef <> '' then
        sDisplayValue := sDisplayValue + sSpelNamRef
      else if sFuncAN <> '' then begin
        sDisplayValue := sDisplayValue + sFuncAN;
        bFuncANUsed := True;
      end
      else
        sDisplayValue := sDisplayValue + AnsiUpperCase(sNormTerm[1]) + MidStr(sNormTerm, 2, Length(sNormTerm) - 1);
    end
    else begin
///////////////////////////////////////////////////////////////////////
//      jsLS3 := ((jsPatch.ValuesByIndex[i + 1] as TJSONArray).Items[0]) as TJSONObject;
//      if (jsLS3.Values['code'] = nil) or (jsLS3.Values['code'].Value <> 'I_LS3') then
//        Continue;
      jsLS3 := nil;
      jlFeatureAssociations := jsLS2.Values['featureAssociations'] as TJSONArray;
      for j := 0 to jlFeatureAssociations.Count - 1 do begin
        jsFeatureAssociation := jlFeatureAssociations.Items[j] as TJSONObject;
        if jsFeatureAssociation.Values['associationCode'].Value = 'I_LS3$next' then begin
          jlLS3 := jsPatch.Values[jsFeatureAssociation.Values['ref'].Value] as TJSONArray;
          if jlLS3 <> nil then begin
            jsLS3 := jlLS3.Items[0] as TJSONObject;
            System.Break;
          end;
        end;
      end;
      if jsLS3 = nil then
        Continue;
///////////////////////////////////////////////////////////////////////
      jsLS3Attributes := jsLS3.Values['attributes'] as TJSONObject;
      if jsLS3Attributes <> nil then begin
        if jsLS3Attributes.Values['txLightChar'] <> nil then begin
          sLightChar := Trim(jsLS3Attributes.Values['txLightChar'].Value);
          ssLines := TStringList.Create;
          ssWords := TStringList.Create;
          ExtractStrings([], [], PWideChar(sLightChar), ssLines);
          maxDistance := 0;
          for j := 0 to ssLines.Count - 1 do begin
            ExtractStrings([' '], [], PWideChar(sLightChar), ssWords);
            sLastWord := ssWords[ssWords.Count - 1];
            sDistance := LeftStr(sLastWord, Length(sLastWord) - 1);
            Val(sDistance, distance, code);
            sLastLetter := sLastWord[Length(sLastWord)];
            if (code = 0) and ((sLastLetter = 'M') or (sLastLetter = 'М')) then
              if distance > maxDistance then
                maxDistance := distance;
          end;
          if maxDistance >= 15 then begin
            sDisplayValue := sDisplayValue + '\b';
            sDisplayValue := sDisplayValue + AnsiUpperCase(sSpelNamRef);
            sDisplayValue := sDisplayValue + '\b-';
          end
          else begin
            sDisplayValue := sDisplayValue + '\b';
            sDisplayValue := sDisplayValue + sSpelNamRef;
            sDisplayValue := sDisplayValue + '\b-';
          end;
        end;
      end;
    end;
    if jsAttributes.Values['txNamEN'] <> nil then begin
      sDisplayValue := sDisplayValue + '\n';
      sDisplayValue := sDisplayValue + '\i';
      sDisplayValue := sDisplayValue + jsAttributes.Values['txNamEN'].Value;
      sDisplayValue := sDisplayValue + '\i-';
    end;
    if not bFuncANUsed and (jsAttributes.Values['txFuncAN'] <> nil) then begin
      sDisplayValue := sDisplayValue + '\n';
      sDisplayValue := sDisplayValue + jsAttributes.Values['txFuncAN'].Value;
    end;
    if jsAttributes.Values['txPlcm'] <> nil then begin
      sDisplayValue := sDisplayValue + '\n';
      sDisplayValue := sDisplayValue + jsAttributes.Values['txPlcm'].Value;
    end;
    jsAttributes.AddPair('displayValue', sDisplayValue);
  end;
  Result := True;
end;

procedure TLoadBookOrMapForm.UpdateLog;
var
  i: Integer;
  sl: TStringList;
begin
  sl := TStringList.Create;
  for i := 0 to m_couchDB.m_ssResponse.Count - 1 do
    sl.Add(m_couchDB.m_ssResponse[i]);
  memoLog.Lines.AddStrings(sl);
  memoLog.Perform(WM_VScroll, SB_BOTTOM, 0);
  sl.Free;
end;

procedure TLoadBookOrMapForm.btnClearLogClick(Sender: TObject);
begin
  memoLog.Lines.Clear;
end;

//const bookTypes: array[0..17] of string = ('I_Catalog', 'I_MapBooNumPoi', 'I_OceMor',
//    'I_GuiProd', 'I_FaxSched', 'I_IceMan', 'I_LitSig', 'I_ModNav', 'I_Pilot', 'I_PortMan',
//    'I_AidNavsDesc', 'I_RadAID', 'I_RulNav', 'I_Sched', 'I_AccurAtl', 'I_OceanWays',
//    'I_RadioTabs', 'I_ReleasNM');
const bookTypes: array[0..16] of string = ('I_Catalog', 'I_MapBooNumPoi', 'I_OceMor',
    'I_GuiProd', 'I_FaxSched', 'I_IceMan', 'I_LitSig', 'I_ModNav', 'I_Pilot', 'I_PortMan',
    'I_RadAID', 'I_RulNav', 'I_Sched', 'I_AccurAtl', 'I_OceanWays', 'I_RadioTabs', 'I_ReleasNM');

function TLoadBookOrMapForm.GetMainBookObject(jsPatch: TJSONObject): TJSONObject;
var
  i, j: Integer;
  sID, sCode: string;
  jsObject: TJSONObject;
begin
  Result := nil;
  if (jsPatch = nil) or (jsPatch.Count = 0) then
    Exit;
  for i := 0 to jsPatch.Count - 1 do begin
    sID := jsPatch.Pairs[i].JsonString.Value;
    if not AnsiStartsStr('O/F/', sID) then
      Continue;
    jsObject := ((jsPatch.Pairs[i].JsonValue as TJSONArray).Items[0]) as TJSONObject;
    sCode := jsObject.Values['code'].Value;
    for j := 0 to High(bookTypes) do
      if bookTypes[j] = sCode then begin
        Result := jsObject;
        Exit;
      end;
  end;
end;

function TLoadBookOrMapForm.IsBookItem(jsObject: TJSONObject): Boolean;
var
  i: Integer;
  sCode: string;
begin
  Result := False;
  if jsObject = nil then
    Exit;
  if jsObject.Values['my_seqNumber'] <> nil then begin
    Result := True;
    Exit;
  end;
  sCode := jsObject.Values['code'].Value;
//  if sCode = 'I_AlphList' then begin
  if sCode = 'I_AlphObj' then begin
    Result := True;
    Exit;
  end;
  for i := 0 to High(bookTypes) do
    if bookTypes[i] = sCode then begin
      Result := True;
      Exit;
    end;
end;

function TLoadBookOrMapForm.MainBookObjectExistsInDB(jsObject: TJSONObject): Boolean;
var
  jsResponse, jsRow, jsAttributes, jsDocument: TJSONObject;
  jlRows: TJSONArray;
  i: Integer;
  sCodeToCompare, sAdmNoToCompare, sCode, sAdmNo: string;
begin
  Result := False;
  if jsObject = nil then
    Exit;
  jsAttributes := jsObject.Values['attributes'] as TJSONObject;
  if (jsAttributes = nil) or (jsAttributes.Values['admNom'] = nil) then
    Exit;
  sCodeToCompare := jsObject.Values['code'].Value;
  sAdmNoToCompare := jsAttributes.Values['admNom'].Value;
  if not m_couchDB.GetBooks then
    Exit;
  jsResponse := TJSONObject.ParseJSONValue(m_couchDB.m_ssResponse.Text) as TJSONObject;
  try
    jlRows := jsResponse.Values['rows'] as TJSONArray;
    if (jlRows = nil) or (jlRows.Count = 0) then
      Exit;
    for i := 0 to jlRows.Count - 1 do begin
      jsRow := jlRows.Items[i] as TJSONObject;
      jsDocument := jsRow.Values['doc'] as TJSONObject;
      sCode := jsDocument.Values['code'].Value;
      if sCode <> sCodeToCompare then
        Continue;
      jsAttributes := jsDocument.Values['attributes'] as TJSONObject;
      if (jsAttributes = nil) or (jsAttributes.Values['admNom'] = nil) then
        Exit;
      sAdmNo := jsAttributes.Values['admNom'].Value;
      if sAdmNo = sAdmNoToCompare then begin
        Result := True;
        Exit;
      end;
    end;
  finally
    jsResponse.Free;
  end;
end;

function TLoadBookOrMapForm.DeleteBookFromDB(sAdmNo: string; bCompress: Boolean = False): Boolean;
var
  sMapFile: string;
begin
  Result := False;
  if sAdmNo = '' then
    Exit;
  if not m_couchDB.DeleteBook(sAdmNo) then
    Exit;
  sMapFile := GetAppDataFolder + 'MyCouchDBClient\' + sAdmNo + '.dm';
  DeleteFile(sMapFile);
  if bCompress then
    if not m_couchDB.Compact(True) then
      Exit;
  Result := True;
end;

// Наличие связей first-next не гарантирует принадлежность к книге
function TLoadBookOrMapForm.GetBookItemsClasses: Boolean;
var
  i, j: Integer;
  infoItem: TFeatureOrInfoItem;
  binding: TBinding;
  bFound: Boolean;
  sBookItemCode: string;
begin
  Result := False;
  if (m_bookItemsClasses = nil) or (m_catalogue = nil) or (m_catalogue.items = nil) or
      (m_catalogue.items.Count = 0) then
    Exit;
  m_bookItemsClasses.Clear;
  for i := 0 to m_catalogue.items.Count - 1 do begin
    if not (m_catalogue.items[i] is TFeatureOrInfoItem) then
      Continue;
    infoItem := m_catalogue.items[i] as TFeatureOrInfoItem;
    if (infoItem.sType <> 'Information') or infoItem.isAbstract then
      Continue;
    sBookItemCode := infoItem.sCode;
    bFound := False;
    while True do begin
      for j := 0 to Length(infoItem.informationBindings) - 1 do begin
        binding := infoItem.informationBindings[j];
        if (binding.role = 'first') or (binding.role = 'next') then begin
          m_bookItemsClasses.Add(sBookItemCode);
          bFound := True;
          System.Break;
        end;
      end;
      if bFound or (infoItem.sParent = '') then
        System.Break;
      infoItem := m_catalogue.items.GetItemByName(infoItem.sParent) as TFeatureOrInfoItem;
    end;
  end;
  m_bookItemsClasses.Sort;
  Result := True;
end;

procedure TLoadBookOrMapForm.UnshieldLinebreaks(jb: TJSONValue);
var
  i: Integer;
  js: TJSONObject;
  jl: TJSONArray;
begin
  if jb = nil then
    Exit;
  if jb is TJSONString then begin
    // Такое присвоение недопустимо
    //jb.Value := StringReplace(jb.Value, '\n', #10, [rfReplaceAll])
  end
  else if jb is TJSONObject then begin
    js := jb as TJSONObject;
    for i := 0 to js.Count - 1 do
      UnshieldLinebreaks(js.Pairs[i].JsonValue);
  end
  else if jb is TJSONArray then begin
    jl := jb as TJSONArray;
    for i := 0 to jl.Count - 1 do
      UnshieldLinebreaks(jl.Items[i]);
  end;
end;

end.
