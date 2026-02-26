unit S101CatalogueUnit;

interface

uses
  SysUtils, Classes, Windows, Controls, Contnrs, StrUtils, DateUtils, System.JSON,
      S101TypesUnit;

type
  TItem = class
  public
    sCode: string;
  end;

  TCatalogueItems = class(TMyObjectList)
  public
    function GetKeyByIndex(index: Integer): string; override;
    function GetItemByName(sName: string): TItem;
  end;

  TAcronymPair = class
  public
    theirAcronym: string;
    ourAcronym: string;
  end;

  TAcronymKey = (KEY_THEIR, KEY_OUR);

  TAcronymPairs = class(TMyObjectList)
  public
    constructor Create(acronymKey: TAcronymKey = KEY_THEIR);
    procedure SortByTheir;
    procedure SortByOur;
    function GetIndexByTheir(their: string): Integer;
    function GetIndexByOur(our: string): Integer;
    function GetOurByTheir(their: string): string;
    function GetTheirByOur(our: string): string;
    function GetKeyByIndex(index: Integer): string; override;
  private
    m_AcronymKey: TAcronymKey;
  end;

  TAcronymDescendants = class
  public
    m_sParent: string;
    m_ssDescendants: TStrings;
    constructor Create(sParent: string);
  end;

  TAcronymsDescendants = class(TMyObjectList)
    function GetKeyByIndex(index: Integer): string; override;
    function AddDescendant(sParent, sDescendant: string): Boolean;
    function GetDescendantsOfParent(sParent: string): TStrings;
  end;

  TNamedItem = class(TItem)
  public
    sDefinition: string;
    sDefinitionSourceIdentifier: string;
    sCitationTitle: string;
    sName: string;
    sType: string;
  end;

  TListedValue = record
    iCode: Integer;
    sDefinition: string;
    sLabel: string;
  end;

  TAttributeItem = class(TNamedItem)
  public
    sUom: string;
    sQuantitySpecification: string;
    sValueType: string;
    lListedValues: array of TListedValue;
  end;

  TAttributeRef = record
    sCode: string;
    multiplicity: record
      lower: Integer;
      upper: Integer;
    end;
    bSequential: Boolean;
    bVoidable: Boolean;
    allowedValues: array of Integer;
  end;

  TAttributeRefArray = array of TAttributeRef;

  TAttributeValueConstraint = record
    sValidationRule: string;
    sDescription: string;
  end;

  TComplexAttributeItem = class(TNamedItem)
  public
    children: array of TAttributeRef;
    attributeValueConstraints: array of TAttributeValueConstraint;
  end;

  TRoleItem = class(TNamedItem)
  public
    isAbstract: Boolean;
  end;

  TObjectItem = class(TNamedItem)
  public
    attributes: array of TAttributeRef;
    attributeValueConstraints: array of TAttributeValueConstraint;
    isAbstract: Boolean;
    sParent: string;
  end;

  TAssociationItem = class(TObjectItem)
  public
    sRole1: string;
    sRole2: string;
  end;

  TBinding = class
  public
    association: string;
    multiplicity: record
      lower: Integer;
      upper: Integer;
    end;
    role: string;
    roletype: Integer;
    targetFeature: string;
    attributeValueConstraints: array of TAttributeValueConstraint;
  end;

  TFeatureOrInfoItem = class(TObjectItem)
  public
    informationBindings: array of TBinding;
  end;

  TTopologicConstraint = record
    sourceGeom: Integer;
    targetGeom: Integer;
    topologicRule: string;
    description: string;
  end;

  TFeatureBinding = class(TBinding)
  public
    topologicConstraints: array of TTopologicConstraint;
  end;

  TRoleTypeOfBinding = class
  public
    m_sSource: string;
    m_sTarget: string;
    m_sRole: string;
    m_sAssociation: string;
    m_iRoleType: Integer;
    constructor Create(sSource, sTarget, sRole, sAssociation: string; iRoleType: Integer); overload;
    constructor Create(other: TRoleTypeOfBinding); overload;
  end;

  TRoleTypesOfBindings = class(TMyObjectList)
    function GetKeyByIndex(index: Integer): string; override;
    function GetRoleTypeOfBinding(sSource, sTarget, sRole: string): Integer;
    function GetItem(sSource, sTarget, sRole: string): TRoleTypeOfBinding;
  end;

  TPermittedPrimitive = record
    code: Integer;
    name: string;
    description: string;
    id: Integer;
  end;

  TFeatureItem = class(TFeatureOrInfoItem)
    featureBindings: array of TFeatureBinding;
    featureUseType: string;
    permittedPrimitives: array of TPermittedPrimitive;
  end;

  TCRSDescription = record
    crsType: string;          // Тип референцной системы координат
    crsDimension: Integer;    // Размерность референцной системы координат
    csType: Integer;          // Тип системы координат:
                              //    1 - эллипсоидальная
                              //    2 - декартова
                              //    3 - вертикальная
    crsAxes: array[0..2] of string; // Оси координат референцной системы
    datumType: string;        // Тип датума
    crstValue: Integer;       // Индекс CRS
  end;

  TSupportedCRSs = array of TCRSDescription;

  TProjectionDescription = record
    projName: string;
    projMethod: Integer;
    projParam1: string;
    projParam2: string;
    projParam3: string;
    projParam4: string;
    projParam5: string;
    codeEPSG: Integer;
  end;

  TSupportedProjections = array of TProjectionDescription;

  TAxisDescription = record
    axisType: string;       // Тип оси координат
    axisDirection: string;  // Направление оси координат
    axtyValue: Integer;     // Код типа оси координат
  end;

  TSupportedAxes = array of TAxisDescription;

  TS101Catalogue = class
  public
    function ReadFromJSON(fileName, logName: string): Boolean;
    function ReadAllAcronymPairs(dirName: string): Boolean;
    function ReadAcronymPairsFromFile(fileName: string): Boolean;
    function ReadSupportedCRSs(fileName: string): Boolean;
    function ReadSupportedAxes(fileName: string): Boolean;
    function ReadSupportedProjections(fileName: string): Boolean;
    function ReadTopicCategories(fileName: string): Boolean;
    function ReadCSVFile(fileName: string; fieldTypes: array of string;
        nLinesMax: Integer; var outArray: Pointer): Integer;
    function FillAcronymsDescendants: Boolean;
    function FillRoleTypesOfBindings: Boolean;
    function InheritAttributes: Boolean;
    function GetNameByCode(sCode: string): string;
  public
    name: string;
    producer: string;
    scope: string;
    versionDate: TDate;
    versionNumber: string;
    items: TCatalogueItems;
    acronymPairs: TAcronymPairs;
    supportedCRSs: TSupportedCRSs;
    supportedAxes: TSupportedAxes;
    supportedProjections: TSupportedProjections;
    acronymsDescendants: TAcronymsDescendants;
    roleTypesOfBindings: TRoleTypesOfBindings;
    topicCategories: TTopicCategories;
  end;

function CompareCatalogueItems(Item1, Item2: Pointer): Integer;
function CompareAcronymsDescendants(Item1, Item2: Pointer): Integer;
function CompareRoleTypesOfBindings(Item1, Item2: Pointer): Integer;

implementation

//uses
//  MyS101ReaderFormUnit;

// --------------------- TS101Catalogue ---------------------

function ImportAttributesFromJSON(_jlAttributes: TJSONArray;
    var attributes: TAttributeRefArray; var sError: string): Boolean;
var
  iAttribute, iAllowedValue: Integer;
  _jsAttribute, _jsMultiplicity: TJSONObject;
  _jlAllowedValues: TJSONArray;
  bError: Boolean;
begin
  sError := '';
  bError := False;
  SetLength(attributes, _jlAttributes.Count);
  for iAttribute := 0 to _jlAttributes.Count - 1 do begin
    _jsAttribute := _jlAttributes.Items[iAttribute] as TJSONObject;
    attributes[iAttribute].sCode := _jsAttribute.Values['code'].Value;
    _jsMultiplicity := _jsAttribute.Values['multiplicity'] as TJSONObject;
    if (_jsMultiplicity.Values['lower'] = nil) or (_jsMultiplicity.Values['upper'] = nil) then begin
      sError := sError + 'Не задана множественность атрибута ' +
          attributes[iAttribute].sCode + #10;
      bError := True;
    end
    else begin
      attributes[iAttribute].multiplicity.lower := TJSONNumber(_jsMultiplicity.Values['lower']).AsInt;
      if _jsMultiplicity.Values['upper'] is TJSONString then begin
        if _jsMultiplicity.Values['upper'].Value = '*' then
          attributes[iAttribute].multiplicity.upper := -1;
      end
      else
        attributes[iAttribute].multiplicity.upper := TJSONNumber(_jsMultiplicity.Values['upper']).AsInt;
    end;
    attributes[iAttribute].bSequential := _jsAttribute.Values['sequential'] is TJSONTrue;
    attributes[iAttribute].bVoidable := _jsAttribute.Values['voidable'] is TJSONTrue;
    _jlAllowedValues := _jsAttribute.Values['allowedValues'] as TJSONArray;
    if (_jlAllowedValues <> nil) and (_jlAllowedValues.Count > 0) then begin
      SetLength(attributes[iAttribute].allowedValues, _jlAllowedValues.Count);
      for iAllowedValue := 0 to _jlAllowedValues.Count - 1 do
        attributes[iAttribute].allowedValues[iAllowedValue] :=
            TJSONNumber(_jlAllowedValues.Items[iAllowedValue]).AsInt;
    end;
  end;
  Result := not bError;
end;

type
  TAttributeValueConstraintArray = array of TAttributeValueConstraint;

function ImportAttributeValueConstraintsFromJSON(_jlAttributeValueConstraints: TJSONArray;
    var attributeValueConstraints: TAttributeValueConstraintArray; var sError: string): Boolean;
var
  bError: Boolean;
  _jsAttributeValueConstraint: TJSONObject;
  iAttributeValueConstraint: Integer;
begin
  sError := '';
  bError := False;
  SetLength(attributeValueConstraints, _jlAttributeValueConstraints.Count);
  for iAttributeValueConstraint := 0 to _jlAttributeValueConstraints.Count - 1 do begin
    _jsAttributeValueConstraint := _jlAttributeValueConstraints.Items[iAttributeValueConstraint] as TJSONObject;
    attributeValueConstraints[iAttributeValueConstraint].sValidationRule :=
        _jsAttributeValueConstraint.Values['validationRule'].Value;
    if (_jsAttributeValueConstraint.Values['description'] <> nil) and
        not (_jsAttributeValueConstraint.Values['description'] is TJSONNull) then
      attributeValueConstraints[iAttributeValueConstraint].sDescription :=
          _jsAttributeValueConstraint.Values['description'].Value;
  end;
  Result := not bError;
end;

function ImportBindingFromJSON(_jsBinding: TJSONObject; var binding: TBinding;
    var sError: string): Boolean;
var
  bError: Boolean;
  _jsMultiplicity: TJSONObject;
  _jlAttributeValueConstraints: TJSONArray;
  sValue: string;
begin
  sError := '';
  bError := False;
  if not (_jsBinding.Values['association'] is TJSONNull) then
    binding.association := _jsBinding.Values['association'].Value;
  _jsMultiplicity := _jsBinding.Values['multiplicity'] as TJSONObject;
  binding.multiplicity.lower := TJSONNumber(_jsMultiplicity.Values['lower']).AsInt;
  if _jsMultiplicity.Values['upper'] is TJSONString then begin
    if _jsMultiplicity.Values['upper'].Value = '*' then
      binding.multiplicity.upper := -1;
  end
  else
    binding.multiplicity.upper := TJSONNumber(_jsMultiplicity.Values['upper']).AsInt;
  binding.role := _jsBinding.Values['role'].Value;
  sValue := _jsBinding.Values['roletype'].Value;
  if sValue = 'association' then
    binding.roletype := 0
  else if sValue = 'aggregation' then
    binding.roletype := 1
  else if sValue = 'composition' then
    binding.roletype := 2
  else begin
    sError := sError + 'Недопустимый тип роли ' + sValue + #10;
    bError := True;
  end;
  binding.targetFeature := _jsBinding.Values['targetFeature'].Value;
  _jlAttributeValueConstraints := _jsBinding.Values['attributeValueConstraints'] as TJSONArray;
  if not ImportAttributeValueConstraintsFromJSON(_jlAttributeValueConstraints,
      TAttributeValueConstraintArray(binding.attributeValueConstraints), sError) then begin
    sError := 'Ошибки в атрибутивных ограничениях:'#10 + sError;
    bError := True;
  end;
  Result := not bError;
end;

function TS101Catalogue.InheritAttributes: Boolean;
var
  iItem, iAttribute, iParentAttribute, iValue: Integer;
  objectItem, parentItem: TObjectItem;
begin
  Result := False;
  if (items = nil) or (items.Count = 0) then
    Exit;
  for iItem := 0 to items.Count - 1 do begin
    if items[iItem] is TObjectItem then begin
      objectItem := items[iItem] as TObjectItem;
      parentItem := objectItem;
      while parentItem.sParent <> '' do begin
        parentItem := items.GetItemByName(parentItem.sParent) as TObjectItem;
        iAttribute := Length(objectItem.attributes);
        SetLength(objectItem.attributes, Length(objectItem.attributes) + Length(parentItem.attributes));
        for iParentAttribute := 0 to Length(parentItem.attributes) - 1 do begin
          with parentItem.attributes[iParentAttribute] do begin
            objectItem.attributes[iAttribute].sCode := sCode;
            objectItem.attributes[iAttribute].multiplicity.lower := multiplicity.lower;
            objectItem.attributes[iAttribute].multiplicity.upper := multiplicity.upper;
            objectItem.attributes[iAttribute].bSequential := bSequential;
            objectItem.attributes[iAttribute].bVoidable := bVoidable;
            SetLength(objectItem.attributes[iAttribute].allowedValues, Length(allowedValues));
            for iValue := 0 to Length(allowedValues) - 1 do
              objectItem.attributes[iAttribute].allowedValues[iValue] := allowedValues[iValue];
          end;
          iAttribute := iAttribute + 1;
        end;
      end;
    end;
  end;
  Result := True;
end;

function TS101Catalogue.ReadFromJSON(fileName, logName: string): Boolean;
var
  fs, logs: TFileStream;
  size: Integer;
  buffer, errorBuffer: TArray<Byte>;
  iYear, iMonth, iDay, code, iItem, iListedValue, iChild, iAllowedValue: Integer;
  iInformationBinding, iFeatureBinding: Integer;
  iPermittedPrimitive, iTopologicConstraint: Integer;
  sDate, sCode, sValue, sError: string;
  item: TItem;
  binding: TBinding;
  featureBinding: TFeatureBinding;
  bError: Boolean;
  _jsCatalogue, _jsItem, _jsListedValue, _jsInformationBinding, _jsFeatureBinding,
      _jsTopologicConstraint, _jsPermittedPrimitive: TJSONObject;
  _jlItems, _jlListedValues, _jlChildren, _jlAttributeValueConstraints,
      _jlAttributes, _jlInformationBindings, _jlFeatureBindings,
      _jlTopologicConstraints, _jlPermittedPrimitives: TJSONArray;
  DestEncoding: TEncoding;
begin
  Result := False;
  if (fileName = '') or not FileExists(fileName) then Exit;
  if logName = '' then Exit;
  bError := False;
  logs := TFileStream.Create(logName, fmCreate);
  fs := TFileStream.Create(fileName, fmOpenRead	or fmShareDenyWrite);
  size := fs.Seek(0, soFromEnd);
  SetLength(buffer, size);
  fs.Seek(0, soFromBeginning);
  fs.Read(buffer[0], size);
  fs.Free;
  _jsCatalogue := nil;
  DestEncoding := TEncoding.ANSI;
  try
    _jsCatalogue := TJSONObject.ParseJSONValue(buffer, 0) as TJSONObject;
    if _jsCatalogue = nil then Exit;
    name := _jsCatalogue.Values['name'].Value;
    producer := _jsCatalogue.Values['producer'].Value;
    scope := _jsCatalogue.Values['scope'].Value;
    sDate := _jsCatalogue.Values['versionDate'].Value;
    if sDate <> '' then begin
      Val(sDate, iYear, code);
      Val(PChar(@sDate[6]), iMonth, code);
      Val(PChar(@sDate[9]), iDay, code);
      versionDate := EncodeDateTime(iYear, iMonth, iDay, 0, 0, 0, 0);
    end;
    versionNumber := _jsCatalogue.Values['versionNumber'].Value;
    _jlItems := _jsCatalogue.Values['items'] as TJSONArray;
    items := TCatalogueItems.Create;
    items.Capacity := _jlItems.Count;
    for iItem := 0 to _jlItems.Count - 1 do begin
      _jsItem := _jlItems.Items[iItem] as TJSONObject;
      sCode := _jsItem.Pairs[0].JsonString.Value;
      _jsItem := _jsItem.Pairs[0].JsonValue as TJSONobject;
      if _jsItem.Values['name'] <> nil then begin
        if _jsItem.Values['type'].Value = 'Attribute' then
          item := TAttributeItem.Create
        else if _jsItem.Values['type'].Value = 'ComplexAttribute' then
          item := TComplexAttributeItem.Create
        else if _jsItem.Values['type'].Value = 'Role' then
          item := TRoleItem.Create
        else if _jsItem.Values['type'].Value = 'InformationAssociation' then
          item := TAssociationItem.Create
        else if _jsItem.Values['type'].Value = 'FeatureAssociation' then
          item := TAssociationItem.Create
        else if _jsItem.Values['type'].Value = 'Information' then
          item := TFeatureOrInfoItem.Create
        else if _jsItem.Values['type'].Value = 'Feature' then
          item := TFeatureItem.Create
        else
          item := TNamedItem.Create;
        if (_jsItem.Values['definition'] <> nil) and not (_jsItem.Values['definition'] is TJSONNull) then
          TNamedItem(item).sDefinition := _jsItem.Values['definition'].Value;
        if (_jsItem.Values['definitionSourceIdentifier'] <> nil) and
            not (_jsItem.Values['definitionSourceIdentifier'] is TJSONNull) then
          TNamedItem(item).sDefinitionSourceIdentifier := _jsItem.Values['definitionSourceIdentifier'].Value;
        if (_jsItem.Values['citationTitle'] <> nil) and not (_jsItem.Values['citationTitle'] is TJSONNull) then
          TNamedItem(item).sCitationTitle := _jsItem.Values['citationTitle'].Value;
        TNamedItem(item).sName := _jsItem.Values['name'].Value;
        TNamedItem(item).sType := _jsItem.Values['type'].Value;
        if item is TAttributeItem then begin
          if (_jsItem.Values['uom'] <> nil) and not (_jsItem.Values['uom'] is TJSONNull) then
            TAttributeItem(item).sUom := _jsItem.Values['uom'].Value;
          if (_jsItem.Values['quantitySpecification'] <> nil) and
              not (_jsItem.Values['quantitySpecification'] is TJSONNull) then
            TAttributeItem(item).sQuantitySpecification := _jsItem.Values['quantitySpecification'].Value;
          TAttributeItem(item).sValueType := _jsItem.Values['valueType'].Value;
          if TAttributeItem(item).sValueType = 'enumeration' then begin
            _jlListedValues := _jsItem.Values['listedValues'] as TJSONArray;
            if (_jlListedValues <> nil) and (_jlListedValues.Count > 0) then begin
              SetLength(TAttributeItem(item).lListedValues, _jlListedValues.Count);
              for iListedValue := 0 to _jlListedValues.Count - 1 do begin
                _jsListedValue := _jlListedValues.Items[iListedValue] as TJSONObject;
                if _jsListedValue.Values['code'] is TJSONNumber then
                  TAttributeItem(item).lListedValues[iListedValue].iCode :=
                      TJSONNumber(_jsListedValue.Values['code']).AsInt;
                TAttributeItem(item).lListedValues[iListedValue].sLabel := _jsListedValue.Values['label'].Value;
                if (_jsListedValue.Values['definition'] <> nil) and
                    not (_jsListedValue.Values['definition'] is TJSONNull) then
                  TAttributeItem(item).lListedValues[iListedValue].sDefinition :=
                      _jsListedValue.Values['definition'].Value;
              end;
            end;
          end;
        end
        else if item is TComplexAttributeItem then begin
          _jlChildren := _jsItem.Values['children'] as TJSONArray;
          if not ImportAttributesFromJSON(_jlChildren,
              TAttributeRefArray(TComplexAttributeItem(item).children), sError) then begin
            sError := 'Ошибки в дочерних атрибутах составного атрибута ' + sCode + ':'#10 + sError;
            errorBuffer := DestEncoding.GetBytes(sError);
            logs.Write(errorBuffer[0], Length(errorBuffer));
            bError := True;
          end;
          _jlAttributeValueConstraints := _jsItem.Values['attributeValueConstraints'] as TJSONArray;
          if not ImportAttributeValueConstraintsFromJSON(_jlAttributeValueConstraints,
              TAttributeValueConstraintArray(TComplexAttributeItem(item).attributeValueConstraints),
              sError) then begin
            sError := 'Ошибки в атрибутивных ограничениях составного атрибута ' + sCode + ':'#10 + sError;
            errorBuffer := DestEncoding.GetBytes(sError);
            logs.Write(errorBuffer[0], Length(errorBuffer));
            bError := True;
          end;
        end
        else if item is TComplexAttributeItem then begin
          _jlChildren := _jsItem.Values['children'] as TJSONArray;
          if not ImportAttributesFromJSON(_jlChildren,
              TAttributeRefArray(TComplexAttributeItem(item).children), sError) then begin
            sError := 'Ошибки в дочерних атрибутах составного атрибута ' + sCode + ':'#10 + sError;
            errorBuffer := DestEncoding.GetBytes(sError);
            logs.Write(errorBuffer[0], Length(errorBuffer));
            bError := True;
          end;
          _jlAttributeValueConstraints := _jsItem.Values['attributeValueConstraints'] as TJSONArray;
          if not ImportAttributeValueConstraintsFromJSON(_jlAttributeValueConstraints,
              TAttributeValueConstraintArray(TComplexAttributeItem(item).attributeValueConstraints),
              sError) then begin
            sError := 'Ошибки в атрибутивных ограничениях составного атрибута ' + sCode + ':'#10 + sError;
            errorBuffer := DestEncoding.GetBytes(sError);
            logs.Write(errorBuffer[0], Length(errorBuffer));
            bError := True;
          end;
        end
        else if item is TRoleItem then begin
          TRoleItem(item).isAbstract := _jsItem.Values['isAbstract'] is TJSONTrue;
        end
        else if item is TObjectItem then begin
          _jlAttributes := _jsItem.Values['attributes'] as TJSONArray;
          if not ImportAttributesFromJSON(_jlAttributes,
              TAttributeRefArray(TObjectItem(item).attributes), sError) then begin
            sError := 'Ошибки в атрибутах класса ' + sCode + ':'#10 + sError;
            errorBuffer := DestEncoding.GetBytes(sError);
            logs.Write(errorBuffer[0], Length(errorBuffer));
            bError := True;
          end;
          _jlAttributeValueConstraints := _jsItem.Values['attributeValueConstraints'] as TJSONArray;
          if not ImportAttributeValueConstraintsFromJSON(_jlAttributeValueConstraints,
              TAttributeValueConstraintArray(TObjectItem(item).attributeValueConstraints),
              sError) then begin
            sError := 'Ошибки в атрибутивных ограничениях класса ' + sCode + ':'#10 + sError;
            errorBuffer := DestEncoding.GetBytes(sError);
            logs.Write(errorBuffer[0], Length(errorBuffer));
            bError := True;
          end;
          TObjectItem(item).isAbstract := _jsItem.Values['isAbstract'] is TJSONTrue;
          TObjectItem(item).sParent := _jsItem.Values['parent'].Value;
          if item is TAssociationItem then begin
            TAssociationItem(item).sRole1 := _jsItem.Values['role1'].Value;
            TAssociationItem(item).sRole2 := _jsItem.Values['role2'].Value;
          end
          else if item is TFeatureOrInfoItem then begin
            _jlInformationBindings := _jsItem.Values['informationBindings'] as TJSONArray;
            SetLength(TFeatureOrInfoItem(item).informationBindings, _jlInformationBindings.Count);
            for iInformationBinding := 0 to _jlInformationBindings.Count - 1 do begin
              _jsInformationBinding := _jlInformationBindings.Items[iInformationBinding] as TJSONObject;
              binding := TBinding.Create;
              if not ImportBindingFromJSON(_jsInformationBinding, binding, sError) then begin
                sError := 'Ошибки в связи ' + binding.role + ':'#10 + sError;
                errorBuffer := DestEncoding.GetBytes(sError);
                logs.Write(errorBuffer[0], Length(errorBuffer));
                bError := True;
              end;
              TFeatureOrInfoItem(item).informationBindings[iInformationBinding] := binding;
            end;
            if item is TFeatureItem then begin
              _jlFeatureBindings := _jsItem.Values['featureBindings'] as TJSONArray;
              SetLength(TFeatureItem(item).featureBindings, _jlFeatureBindings.Count);
              for iFeatureBinding := 0 to _jlFeatureBindings.Count - 1 do begin
                _jsFeatureBinding := _jlFeatureBindings.Items[iFeatureBinding] as TJSONObject;
                featureBinding := TFeatureBinding.Create;
                if not ImportBindingFromJSON(_jsFeatureBinding, TBinding(featureBinding), sError) then begin
                  sError := 'Ошибки в связи ' + featureBinding.role + ':'#10 + sError;
                  errorBuffer := DestEncoding.GetBytes(sError);
                  logs.Write(errorBuffer[0], Length(errorBuffer));
                  bError := True;
                end;
                _jlTopologicConstraints := _jsFeatureBinding.Values['topologicConstraints'] as TJSONArray;
                SetLength(featureBinding.topologicConstraints, _jlTopologicConstraints.Count);
                for iTopologicConstraint := 0 to _jlTopologicConstraints.Count - 1 do begin
                  _jsTopologicConstraint := _jlTopologicConstraints.Items[iTopologicConstraint] as TJSONObject;
                  with featureBinding.topologicConstraints[iTopologicConstraint] do begin
                    sValue := _jsTopologicConstraint.Values['sourceGeom'].Value;
                    if sValue = 'Point' then
                      sourceGeom := 0
                    else if sValue = 'Curve' then
                      sourceGeom := 1
                    else if sValue = 'Surface' then
                      sourceGeom := 2
                    else
                      sourceGeom := -1;
                    sValue := _jsTopologicConstraint.Values['targetGeom'].Value;
                    if sValue = 'Point' then
                      targetGeom := 0
                    else if sValue = 'Curve' then
                      targetGeom := 1
                    else if sValue = 'Surface' then
                      targetGeom := 2
                    else
                      targetGeom := -1;
                    topologicRule := _jsTopologicConstraint.Values['topologicRule'].Value;
                    if (_jsTopologicConstraint.Values['description'] <> nil) and
                        not (_jsTopologicConstraint.Values['description'] is TJSONNull) then
                      description := _jsTopologicConstraint.Values['description'].Value;
                  end;
                end;
                TFeatureItem(item).featureBindings[iFeatureBinding] := featureBinding;
              end;
              TFeatureItem(item).featureUseType := _jsItem.Values['featureUseType'].Value;
              _jlPermittedPrimitives := _jsItem.Values['permittedPrimitives'] as TJSONArray;
              SetLength(TFeatureItem(item).permittedPrimitives, _jlPermittedPrimitives.Count);
              for iPermittedPrimitive := 0 to _jlPermittedPrimitives.Count - 1 do begin
                _jsPermittedPrimitive := _jlPermittedPrimitives.Items[iPermittedPrimitive] as TJSONObject;
                with TFeatureItem(item).permittedPrimitives[iPermittedPrimitive] do begin
                  code := TJSONNumber(_jsPermittedPrimitive.Values['Code']).AsInt;
                  name := _jsPermittedPrimitive.Values['Name'].Value;
                  if not (_jsPermittedPrimitive.Values['Description'] is TJSONNull) then
                    description := _jsPermittedPrimitive.Values['Description'].Value;
                  id := TJSONNumber(_jsPermittedPrimitive.Values['Id']).AsInt;
                end;
              end;
            end;
          end;
        end;
      end
      else
        item := TItem.Create;
      item.sCode := sCode;
      items.Add(item);
    end;
    if not bError then begin
      items.Sort(CompareCatalogueItems);
      InheritAttributes;
      sError := 'Каталог успешно загружен'#10;
      errorBuffer := DestEncoding.GetBytes(sError);
      logs.Write(errorBuffer[0], Length(errorBuffer));
    end;
    Result := not bError;
  finally
    _jsCatalogue.Free;
    SetLength(errorBuffer, 0);
    SetLength(buffer, 0);
    logs.Free;
  end;
end;

function TS101Catalogue.ReadAcronymPairsFromFile(fileName: string): Boolean;
var
  fs: TFileStream;
  bufLen, bytesRead, nLines, iLine, iStart, iStop: Integer;
  pcBuffer: array of Char;
  sLines: TStrings;
  acronymPair: TAcronymPair;
begin
  Result := False;
  if (fileName = '') or not FileExists(fileName) then Exit;
  fs := TFileStream.Create(fileName, fmOpenRead	or fmShareDenyWrite);
  bufLen := fs.Seek(0, soFromEnd);
  SetLength(pcBuffer, bufLen + 1);
  ZeroMemory(pcBuffer, bufLen + 1);
  fs.Seek(0, soFromBeginning);
  bytesRead := fs.Read(PChar(pcBuffer)^, bufLen);
  fs.Free;
  if bytesRead <> bufLen then Exit;
  sLines := TStringList.Create;
  nLines := ExtractStrings([], [], PChar(pcBuffer), sLines);
  acronymPairs.Capacity := acronymPairs.Count + nLines;
  for iLine := 0 to nLines - 1 do begin
    acronymPair := TAcronymPair.Create;
    iStart := 1;
    iStop := PosEx(';', sLines[iLine], iStart);
    acronymPair.theirAcronym := MidStr(sLines[iLine], iStart, iStop - iStart);
    iStart := iStop + 1;
    iStop := Length(sLines[iLine]) + 1;
    acronymPair.ourAcronym := MidStr(sLines[iLine], iStart, iStop - iStart);
    acronymPairs.Add(acronymPair);
  end;
  sLines.Free;
  SetLength(pcBuffer, 0);
  Result := True;
end;

const fileNames: array[0..7] of string = (
  'Associations',
  'Attributes',
  'ComplexAttributes',
  'Features',
  'InfoTypes',
  'MetaAttributes',
  'MetadataFeatures',
  'Roles'
);

function TS101Catalogue.ReadAllAcronymPairs(dirName: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  if (dirName = '') or not DirectoryExists(dirName) then Exit;
  if acronymPairs = nil then
    acronymPairs := TAcronymPairs.Create;
  acronymPairs.Clear;
  for i := 0 to Length(fileNames) - 1 do
    if not ReadAcronymPairsFromFile(dirName + fileNames[i] + '.csv') then Exit;
  if not FillAcronymsDescendants then Exit;
  if not FillRoleTypesOfBindings then Exit;
  Result := True;
end;

const crsFieldTypes: array[0..7] of string = ('string', 'Integer', 'Integer',
    'string', 'string', 'string', 'string', 'Integer');

function TS101Catalogue.ReadSupportedCRSs(fileName: string): Boolean;
var
  nLines: Integer;
begin
  SetLength(supportedCRSs, 100);
  nLines := ReadCSVFile(fileName, crsFieldTypes, 100, Pointer(supportedCRSs));
  SetLength(supportedCRSs, nLines);
  Result := nLines > 0;
end;

const axesFieldTypes: array[0..2] of string = ('string', 'string', 'Integer');

function TS101Catalogue.ReadSupportedAxes(fileName: string): Boolean;
var
  nLines: Integer;
begin
  SetLength(supportedAxes, 100);
  nLines := ReadCSVFile(fileName, axesFieldTypes, 100, Pointer(supportedAxes));
  SetLength(supportedAxes, nLines);
  Result := nLines > 0;
end;

const projFieldTypes: array[0..7] of string = ('string', 'Integer', 'string',
    'string', 'string', 'string', 'string', 'Integer');

function TS101Catalogue.ReadSupportedProjections(fileName: string): Boolean;
var
  nLines: Integer;
begin
  SetLength(supportedProjections, 100);
  nLines := ReadCSVFile(fileName, projFieldTypes, 100, Pointer(supportedProjections));
  SetLength(supportedProjections, nLines);
  Result := nLines > 0;
end;

const topicCategoriesTypes: array[0..1] of string = ('Integer', 'string');

function TS101Catalogue.ReadTopicCategories(fileName: string): Boolean;
var
  nLines: Integer;
begin
  SetLength(topicCategories, 100);
  nLines := ReadCSVFile(fileName, topicCategoriesTypes, 100, Pointer(topicCategories));
  SetLength(topicCategories, nLines);
  Result := nLines > 0;
end;

function TS101Catalogue.ReadCSVFile(fileName: string; fieldTypes: array of string;
    nLinesMax: Integer; var outArray: Pointer): Integer;
const emptyStr = 'empty';
var
  tfCSV: TextFile;
  sLine, sLineMod: string;
  sValues: TStrings;
  iStart, iStop, nValues, i, recSize, code, nLines: Integer;
  curP: Pointer;
  pInt: PInteger;
  pStr: PString;
begin
  Result := 0;
  if (fileName = '') or not FileExists(fileName) then
    Exit;
  nLines := 0;
  AssignFile(tfCSV, fileName);
  Reset(tfCSV);
  while not Eof(tfCSV) do begin
    ReadLn(tfCSV, sLine);
    if sLine = '' then
      Continue;
    nLines := nLines + 1;
  end;
  CloseFile(tfCSV);
  if nLines = 0 then
    Exit;
  if nLines > nLinesMax then
    nLines := nLinesMax;
  Reset(tfCSV);
  recSize := 0;
  for i := 0 to Length(fieldTypes) - 1 do
    if fieldTypes[i] = 'string' then
      recSize := recSize + sizeof(PChar)
    else if fieldTypes[i] = 'Integer' then
      recSize := recSize + sizeof(Integer);
//  outArray := AllocMem(recSize * nLines);
  ZeroMemory(outArray, recSize * nLines);
  sValues := TStringList.Create;
  curP := outArray;
  while not Eof(tfCSV) do begin
    ReadLn(tfCSV, sLine);
    if sLine = '' then
      Continue;
    sLineMod := '';
    iStart := 1;
    while True do begin
      iStop := PosEx(';', sLine, iStart);
      if iStop = 0 then
        iStop := Length(sLine) + 1;
      if iStop = iStart then
        sLineMod := sLineMod + emptyStr
      else
        sLineMod := sLineMod + MidStr(sLine, iStart, iStop - iStart);
      if iStop <= Length(sLine) then
        sLineMod := sLineMod + ';';
      if iStop = Length(sLine) then
        sLineMod := sLineMod + emptyStr;
      if iStop >= Length(sLine) then
        Break;
      iStart := iStop + 1;
    end;
    sValues.Clear;
    nValues := ExtractStrings([';'], [], PChar(sLineMod), sValues);
    if nValues <> Length(fieldTypes) then
      Exit;
    for i := 0 to nValues - 1 do begin
      if sValues[i] = emptyStr then
        sValues[i] := '';
      if fieldTypes[i] = 'string' then begin
        pStr := PString(curP);
        pStr^ := sValues[i];
        curP := PChar(curP) + sizeof(PChar);
      end
      else if fieldTypes[i] = 'Integer' then begin
        pInt := PInteger(curP);
        Val(sValues[i], pInt^, code);
        if code <> 0 then
          Exit;
        curP := PChar(curP) + sizeof(Integer);
      end
      else
        Exit;
    end;
  end;
  CloseFile(tfCSV);
  sValues.Free;
  Result := nLines;
end;

function TS101Catalogue.FillAcronymsDescendants: Boolean;
var
  iItem: Integer;
  featureOrInfoItem, curFeatureOrInfoItem: TFeatureOrInfoItem;
begin
  Result := False;
  if (items = nil) or (items.Count = 0) then
    Exit;
  if acronymsDescendants = nil then
    acronymsDescendants := TAcronymsDescendants.Create
  else
    acronymsDescendants.Clear;
  for iItem := 0 to items.Count - 1 do begin
    if items[iItem] is TFeatureOrInfoItem then begin
      featureOrInfoItem := items[iItem] as TFeatureOrInfoItem;
      if acronymPairs.GetTheirByOur(featureOrInfoItem.sCode) <> '' then begin
        curFeatureOrInfoItem := featureOrInfoItem;
        while curFeatureOrInfoItem.sParent <> '' do begin
          acronymsDescendants.AddDescendant(curFeatureOrInfoItem.sParent, featureOrInfoItem.sCode);
          curFeatureOrInfoItem := items.GetItemByName(curFeatureOrInfoItem.sParent) as TFeatureOrInfoItem;
        end;
      end;
    end;
  end;
  acronymsDescendants.Sort(CompareAcronymsDescendants);
  Result := True;
end;

function TS101Catalogue.FillRoleTypesOfBindings: Boolean;
var
  iItem, iBinding, iDescendant: Integer;
  featureOrInfoItem, curFeatureOrInfoItem: TFeatureOrInfoItem;
  curFeatureItem: TFeatureItem;
  binding: TBinding;
  roleTypeOfBinding: TRoleTypeOfBinding;
  descendants: TStrings;
begin
  Result := False;
  if (items = nil) or (items.Count = 0) then
    Exit;
  if roleTypesOfBindings = nil then
    roleTypesOfBindings := TRoleTypesOfBindings.Create
  else
    roleTypesOfBindings.Clear;
  for iItem := 0 to items.Count - 1 do begin
    if items[iItem] is TFeatureOrInfoItem then begin
      featureOrInfoItem := items[iItem] as TFeatureOrInfoItem;
      if acronymPairs.GetTheirByOur(featureOrInfoItem.sCode) <> '' then begin
        curFeatureOrInfoItem := featureOrInfoItem;
        repeat
          for iBinding := 0 to Length(curFeatureOrInfoItem.informationBindings) - 1 do begin
            binding := curFeatureOrInfoItem.informationBindings[iBinding];
            if acronymPairs.GetTheirByOur(binding.targetFeature) <> '' then begin
              roleTypeOfBinding := TRoleTypeOfBinding.Create(featureOrInfoItem.sCode,
                  binding.targetFeature, binding.role, binding.association, binding.roletype);
              roleTypesOfBindings.Add(roleTypeOfBinding);
            end
            else begin
              descendants := acronymsDescendants.GetDescendantsOfParent(binding.targetFeature);
              if descendants <> nil then
                for iDescendant := 0 to descendants.Count - 1 do begin
                  roleTypeOfBinding := TRoleTypeOfBinding.Create(featureOrInfoItem.sCode,
                      descendants[iDescendant], binding.role, binding.association, binding.roletype);
                  roleTypesOfBindings.Add(roleTypeOfBinding);
                end;
            end;
          end;
          if curFeatureOrInfoItem is TFeatureItem then begin
            curFeatureItem := curFeatureOrInfoItem as TFeatureItem;
            for iBinding := 0 to Length(curFeatureItem.featureBindings) - 1 do begin
              binding := curFeatureItem.featureBindings[iBinding];
              if acronymPairs.GetTheirByOur(binding.targetFeature) <> '' then begin
                roleTypeOfBinding := TRoleTypeOfBinding.Create(featureOrInfoItem.sCode,
                    binding.targetFeature, binding.role, binding.association, binding.roletype);
                roleTypesOfBindings.Add(roleTypeOfBinding);
              end
              else begin
                descendants := acronymsDescendants.GetDescendantsOfParent(binding.targetFeature);
                if descendants <> nil then
                  for iDescendant := 0 to descendants.Count - 1 do begin
                    roleTypeOfBinding := TRoleTypeOfBinding.Create(featureOrInfoItem.sCode,
                        descendants[iDescendant], binding.role, binding.association, binding.roletype);
                    roleTypesOfBindings.Add(roleTypeOfBinding);
                  end;
              end;
            end;
          end;
          if curFeatureOrInfoItem.sParent = '' then
            Break;
          curFeatureOrInfoItem := items.GetItemByName(curFeatureOrInfoItem.sParent) as TFeatureOrInfoItem
        until False;
      end;
    end;
  end;
  roleTypesOfBindings.Sort(CompareRoleTypesOfBindings);
  Result := True;
end;

function TS101Catalogue.GetNameByCode(sCode: string): string;
var
  item: TItem;
begin
  Result := '';
  if (items = nil) or (items.Count = 0) then
    Exit;
  item := items.GetItemByName(sCode);
  if item is TNamedItem then
    Result := TNamedItem(item).sName
  else Result := '';
end;

// --------------------- TCatalogueItems ---------------------

function TCatalogueItems.GetKeyByIndex(index: Integer): string;
begin
  Result := TItem(Self[index]).sCode;
end;

function TCatalogueItems.GetItemByName(sName: string): TItem;
var
  index: Integer;
begin
  index := GetIndexByKey(sName);
  if index >= 0 then
    Result := Self[index] as TItem
  else
    Result := nil;
end;

function CompareCatalogueItems(Item1, Item2: Pointer): Integer;
var
  catalogueItem1, catalogueItem2: TItem;
begin
  catalogueItem1 := TItem(Item1);
  catalogueItem2 := TItem(Item2);
  Result := CompareStr(catalogueItem1.sCode, catalogueItem2.sCode);
end;

// --------------------- TAcronymPairs ---------------------

constructor TAcronymPairs.Create(acronymKey: TAcronymKey = KEY_THEIR);
begin
  m_AcronymKey := acronymKey;
end;

function TAcronymPairs.GetKeyByIndex(index: Integer): string;
begin
  if m_AcronymKey = KEY_THEIR then
    Result := TAcronymPair(Self[index]).theirAcronym
  else
    Result := TAcronymPair(Self[index]).ourAcronym;
end;

function CompareByTheir(Item1, Item2: Pointer): Integer;
var
  pair1, pair2: TAcronymPair;
begin
  pair1 := TAcronymPair(Item1);
  pair2 := TAcronymPair(Item2);
  Result := CompareStr(pair1.theirAcronym, pair2.theirAcronym);
end;

function CompareByOur(Item1, Item2: Pointer): Integer;
var
  pair1, pair2: TAcronymPair;
begin
  pair1 := TAcronymPair(Item1);
  pair2 := TAcronymPair(Item2);
  Result := CompareStr(pair1.ourAcronym, pair2.ourAcronym);
end;

procedure TAcronymPairs.SortByTheir;
begin
  Sort(CompareByTheir);
  m_AcronymKey := KEY_THEIR;
end;

procedure TAcronymPairs.SortByOur;
begin
  Sort(CompareByOur);
  m_AcronymKey := KEY_OUR;
end;

function TAcronymPairs.GetIndexByTheir(their: string): Integer;
begin
  Result := -1;
  if Count = 0 then Exit;
  if m_AcronymKey <> KEY_THEIR then
    SortByTheir;
  Result := GetIndexByKey(their);
end;

function TAcronymPairs.GetIndexByOur(our: string): Integer;
begin
  Result := -1;
  if Count = 0 then Exit;
  if m_AcronymKey <> KEY_OUR then
    SortByOur;
  Result := GetIndexByKey(our);
end;

function TAcronymPairs.GetOurByTheir(their: string): string;
var
  index: Integer;
begin
  index := GetIndexByTheir(their);
  if index < 0 then begin
    Result := their + g_unknownAcronymMarker;
    Exit;
  end;
  Result := (Self[index] as TAcronymPair).ourAcronym;
end;

function TAcronymPairs.GetTheirByOur(our: string): string;
var
  index: Integer;
begin
  Result := '';
  index := GetIndexByOur(our);
  if index < 0 then begin
    //Result := our + g_unknownAcronymMarker;
    Exit;
  end;
  Result := (Self[index] as TAcronymPair).theirAcronym;
end;

// --------------------- TAcronymsDescendants ---------------------

constructor TAcronymDescendants.Create(sParent: string);
begin
  m_sParent := sParent;
  m_ssDescendants := TStringList.Create;
end;

function TAcronymsDescendants.GetKeyByIndex(index: Integer): string;
begin
  Result := TAcronymDescendants(Self[index]).m_sParent;
end;

function TAcronymsDescendants.AddDescendant(sParent, sDescendant: string): Boolean;
var
  iParent, iDescendant: Integer;
  acronymDescendants: TAcronymDescendants;
begin
  Result := False;
  for iParent := 0 to Count - 1 do begin
    acronymDescendants := Self[iParent] as TAcronymDescendants;
    if acronymDescendants.m_sParent = sParent then
    begin
      for iDescendant := 0 to acronymDescendants.m_ssDescendants.Count - 1 do
        if acronymDescendants.m_ssDescendants[iDescendant] = sDescendant then
          Exit;
      Result := acronymDescendants.m_ssDescendants.Add(sDescendant) >= 0;
      Exit;
    end;
  end;
  acronymDescendants := TAcronymDescendants.Create(sParent);
  acronymDescendants.m_ssDescendants.Add(sDescendant);
  Result := Add(acronymDescendants) >= 0;
end;

function TAcronymsDescendants.GetDescendantsOfParent(sParent: string): TStrings;
var
  index: Integer;
begin
  index := GetIndexByKey(sParent);
  if index >= 0 then
    Result := TAcronymDescendants(Self[index]).m_ssDescendants
  else
    Result := nil;
end;

function CompareAcronymsDescendants(Item1, Item2: Pointer): Integer;
var
  acronymDescendantsItem1, acronymDescendantsItem2: TAcronymDescendants;
begin
  acronymDescendantsItem1 := TAcronymDescendants(Item1);
  acronymDescendantsItem2 := TAcronymDescendants(Item2);
  Result := CompareStr(acronymDescendantsItem1.m_sParent, acronymDescendantsItem2.m_sParent);
end;

// --------------------- TRoleTypeOfBinding ---------------------

constructor TRoleTypeOfBinding.Create(sSource, sTarget, sRole, sAssociation: string; iRoleType: Integer);
begin
  m_sSource := sSource;
  m_sTarget := sTarget;
  m_sRole := sRole;
  m_sAssociation := sAssociation;
  m_iRoleType := iRoleType;
end;

constructor TRoleTypeOfBinding.Create(other: TRoleTypeOfBinding);
begin
  m_sSource := other.m_sSource;
  m_sTarget := other.m_sTarget;
  m_sRole := other.m_sRole;
  m_sAssociation := other.m_sAssociation;
  m_iRoleType := other.m_iRoleType;
end;

// --------------------- TRoleTypesOfBindings ---------------------

function TRoleTypesOfBindings.GetKeyByIndex(index: Integer): string;
begin
  with TRoleTypeOfBinding(Self[index]) do
    Result := m_sSource + '_' + m_sTarget + '_' + m_sRole;
end;

function TRoleTypesOfBindings.GetRoleTypeOfBinding(sSource, sTarget, sRole: string): Integer;
var
  index: Integer;
begin
  index := GetIndexByKey(sSource + '_' + sTarget + '_' + sRole);
  if index >= 0 then
    Result := TRoleTypeOfBinding(Self[index]).m_iRoleType
  else
    Result := -1;
end;

function TRoleTypesOfBindings.GetItem(sSource, sTarget, sRole: string): TRoleTypeOfBinding;
var
  index: Integer;
begin
  index := GetIndexByKey(sSource + '_' + sTarget + '_' + sRole);
  if index >= 0 then
    Result := TRoleTypeOfBinding(Self[index])
  else
    Result := nil;
end;

function CompareRoleTypesOfBindings(Item1, Item2: Pointer): Integer;
var
  roleTypeItem1, roleTypeItem2: TRoleTypeOfBinding;
begin
  roleTypeItem1 := TRoleTypeOfBinding(Item1);
  roleTypeItem2 := TRoleTypeOfBinding(Item2);
  Result := CompareStr(roleTypeItem1.m_sSource + '_' + roleTypeItem1.m_sTarget + '_' + roleTypeItem1.m_sRole,
      roleTypeItem2.m_sSource + '_' + roleTypeItem2.m_sTarget + '_' + roleTypeItem2.m_sRole);
end;

end.
