unit S101TypesUnit;

interface

uses
  Classes, Contnrs, SysUtils, System.JSON;

type
  PInteger = ^Integer;
  PString = ^string;
  PDouble = ^Double;

  TMyObjectList = class(TObjectList)
  public
    constructor Create; overload;
    constructor Create(AOwnsObjects: Boolean); overload;
    function GetKeyByIndex(index: Integer): string; virtual; abstract;
    function GetIndexByKey(sKey: string): Integer;
    procedure Sort(Compare: TListSortCompare);
  private
    m_bSorted: Boolean;
  end;

  TIMyObjectList = class(TObjectList)
  public
    constructor Create; overload;
    constructor Create(AOwnsObjects: Boolean); overload;
    function GetKeyByIndex(index: Integer): Integer; virtual; abstract;
    function GetIndexByKey(iKey: Integer): Integer;
    procedure Sort(Compare: TListSortCompare);
  private
    m_bSorted: Boolean;
  end;

  TKeyDocPair = class
    sKey: string;
    jsDoc: TJSONObject;
    constructor Create(_sKey: string; _jsDoc: TJSONObject);
    destructor Destroy; override;
  end;

  TKeyDocPairs = class(TMyObjectList)
    function GetKeyByIndex(index: Integer): string; override;
  end;

  TKeyIValue = class
    sGUID: string;
    iValue: Integer;
    constructor Create(_sGUID: string; _iValue: Integer);
  end;

  TKeyIValueList = class(TMyObjectList)
    function GetKeyByIndex(index: Integer): string; override;
    function GetIValueByKey(sKey: string): Integer;
    procedure SortByKey;
  end;

  TTopicCategory = record
    code: Integer;
    name: string;
  end;

  TTopicCategories = array of TTopicCategory;

  TReadExportMethod = (ReadS101Binary, ExportToJSON, ReadS101JSON, ExportToBinary);

// —татусы завершени€ потока
const TERM_STATUS_SUCCESS   = 0; // успешное завершение
const TERM_STATUS_USERSTOP  = 1; // расчет прерван оператором
const TERM_STATUS_ERROR     = 2; // ошибка при расчете

const CONVERT_CC_TO_C = True;
const CONVERT_SOUNDG_MP3_TO_P = True;
//const CLOSE_RING = True;
const horzEPS = 1e-7;
const vertEPS = 1e-2;
const AssociationTypes: array[0..2] of string = ('Association', 'Aggregation', 'Composition');

function CompareDocKeys(item1, item2: Pointer): Integer;
function CompareKeyIValueItems(Item1, Item2: Pointer): Integer;

var
  g_convertCCtoC: Boolean;
  g_convertSoundgMP3toP: Boolean;
  g_unknownAcronymMarker: string;
  g_wrongValueMarker: string;

implementation

// --------------------- TMyObjectList ---------------------

constructor TMyObjectList.Create;
begin
  m_bSorted := False;
end;

constructor TMyObjectList.Create(AOwnsObjects: Boolean);
begin
  inherited Create(AOwnsObjects);
  m_bSorted := False;
end;

function TMyObjectList.GetIndexByKey(sKey: string): Integer;
var
  i, i1, i2: Integer;
begin
  Result := -1;
  if Count = 0 then Exit;
  if m_bSorted then begin
    i1 := 0;
    i2 := Count - 1;
    while True do begin
      if i2 - i1 <= 1 then begin
        if GetKeyByIndex(i1) = sKey then
          Result := i1
        else if GetKeyByIndex(i2) = sKey then
            Result := i2;
        Exit;
      end;
      i := (i1 + i2) div 2;
      if GetKeyByIndex(i) < sKey then
        i1 := i
      else if GetKeyByIndex(i) > sKey then
        i2 := i
      else begin
        Result := i;
        Exit;
      end;
    end;
  end
  else
    for i := 0 to Count - 1 do begin
      if GetKeyByIndex(i) = sKey then begin
        Result := i;
        Exit;
      end;
    end;
end;

procedure TMyObjectList.Sort(Compare: TListSortCompare);
begin
  TObjectList(Self).Sort(Compare);
  m_bSorted := True;
end;

// --------------------- TIMyObjectList ---------------------

constructor TIMyObjectList.Create;
begin
  m_bSorted := False;
end;

constructor TIMyObjectList.Create(AOwnsObjects: Boolean);
begin
  inherited Create(AOwnsObjects);
  m_bSorted := False;
end;

function TIMyObjectList.GetIndexByKey(iKey: Integer): Integer;
var
  i, i1, i2: Integer;
begin
  Result := -1;
  if Count = 0 then Exit;
  if m_bSorted then begin
    i1 := 0;
    i2 := Count - 1;
    while True do begin
      if i2 - i1 <= 1 then begin
        if GetKeyByIndex(i2) <= iKey then
          Result := i2
        else
          Result := i1;
        Exit;
      end;
      i := (i1 + i2) div 2;
      if GetKeyByIndex(i) < iKey then
        i1 := i
      else if GetKeyByIndex(i) > iKey then
        i2 := i
      else begin
        Result := i;
        Exit;
      end;
    end;
  end
  else
    for i := 0 to Count - 1 do begin
      if GetKeyByIndex(i) = iKey then begin
        Result := i;
        Exit;
      end;
    end;
end;

procedure TIMyObjectList.Sort(Compare: TListSortCompare);
begin
  TObjectList(Self).Sort(Compare);
  m_bSorted := True;
end;

// --------------------- TKeyDocPairs ---------------------

constructor TKeyDocPair.Create(_sKey: string; _jsDoc: TJSONObject);
begin
  sKey := _sKey;
  jsDoc := _jsDoc;
end;

destructor TKeyDocPair.Destroy;
begin
  sKey := '';
  jsDoc := nil;
end;

function TKeyDocPairs.GetKeyByIndex(index: Integer): string;
var
  keyDocPair: TKeyDocPair;
begin
  Result := '';
  if (index < 0) or (index >= Count) or (Items[index] = nil) then
    Exit;
  keyDocPair := Items[index] as TKeyDocPair;
  Result := keyDocPair.sKey;
end;

function CompareDocKeys(item1, item2: Pointer): Integer;
var
  keyDocPair1, keyDocPair2: TKeyDocPair;
begin
  keyDocPair1 := TKeyDocPair(item1);
  keyDocPair2 := TKeyDocPair(item2);
  Result := CompareStr(keyDocPair1.sKey, keyDocPair2.sKey);
end;

// --------------------- TKeyIValueList ---------------------

constructor TKeyIValue.Create(_sGUID: string; _iValue: Integer);
begin
  sGUID := _sGUID;
  iValue := _iValue;
end;

function TKeyIValueList.GetKeyByIndex(index: Integer): string;
begin
  Result := '';
  if (index < 0) or (index >= Count) then
    Exit;
  Result := TKeyIValue(Self[index]).sGUID;
end;

function TKeyIValueList.GetIValueByKey(sKey: string): Integer;
var
  index: Integer;
begin
  Result := -1;
  index := GetIndexByKey(sKey);
  if index < 0 then
    Exit;
  Result := TKeyIValue(Self[index]).iValue;
end;

function CompareKeyIValueItems(Item1, Item2: Pointer): Integer;
var
  keyIValueItem1, keyIValueItem2: TKeyIValue;
begin
  keyIValueItem1 := TKeyIValue(Item1);
  keyIValueItem2 := TKeyIValue(Item2);
  Result := CompareStr(keyIValueItem1.sGUID, keyIValueItem2.sGUID);
end;

procedure TKeyIValueList.SortByKey;
begin
  Sort(CompareKeyIValueItems);
end;

end.
