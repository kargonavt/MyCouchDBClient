unit MyCouchDBClientFormUnit;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, Contnrs,
  Dialogs, StdCtrls, Menus, StrUtils, Math, IniFiles, httpsend, synacode, ComCtrls,
  StdActns, ActnList, ActnCtrls, ToolWin, ActnMan, ActnMenus, XPStyleActnCtrls, ImgList,
  ExtCtrls, ShowPictureFormUnit, Jpeg, AbZipper, AbBase, AbBrowse, AbZBrows, AbUnzper, AbArcTyp,
  Clipbrd, ComObj, Registry, OTypes, dmw_Use, obj_use, S101CatalogueUnit, AboutFormUnit,
  CouchDBUnit, LoadBookOrMapFormUnit, QueryFormUnit, Office_TLB, Word_TLB, OleCtrls, Xdmx_TLB,
  ConnectionParamsFormUnit, synautil, S101TypesUnit, xmldom, XMLIntf,
  msxmldom, XMLDoc, SelectCacheFolderFormUnit, SHDocVw, mshtml, DOMEventHandlerUnit,
  ShellAPI, System.Actions, System.JSON, System.UITypes;

const
  MAX_TAB_STOPS = 32;
  PFM_STARTINDENT =	$00000001;
  PFM_RIGHTINDENT =	$00000002;
  PFM_OFFSET = $00000004;
  PFM_ALIGNMENT	=	$00000008;
  PFM_TABSTOPS = $00000010;
  PFM_NUMBERING = $00000020;
  PFM_OFFSETINDENT = $80000000;

  // PARAFORMAT 2.0 masks and effects
  PFM_SPACEBEFORE = $00000040;
  PFM_SPACEAFTER = $00000080;
  PFM_LINESPACING = $00000100;
  PFM_STYLE = $00000400;
  PFM_BORDER = $00000800;
  PFM_SHADING = $00001000;
  PFM_NUMBERINGSTYLE = $00002000;	// RE 3.0
  PFM_NUMBERINGTAB = $00004000;	// RE 3.0
  PFM_NUMBERINGSTART = $00008000;	// RE 3.0

  PFM_RTLPARA = $00010000;
  PFM_KEEP = $00020000;	// (*)
  PFM_KEEPNEXT = $00040000;	// (*)
  PFM_PAGEBREAKBEFORE = $00080000;	// (*)
  PFM_NOLINENUMBER = $00100000;	// (*)
  PFM_NOWIDOWCONTROL = $00200000;	// (*)
  PFM_DONOTHYPHEN = $00400000;	// (*)
  PFM_SIDEBYSIDE = $00800000;	// (*)

  // The following two paragraph-format properties are read only
  PFM_COLLAPSED = $01000000;	// RE 3.0
  PFM_OUTLINELEVEL = $02000000;	// RE 3.0
  PFM_BOX = $04000000;	// RE 3.0
  PFM_RESERVED2 = $08000000;	// RE 4.0
  PFM_TABLEROWDELIMITER = $10000000;	// RE 4.0
  PFM_TEXTWRAPPINGBREAK = $20000000;	// RE 3.0
  PFM_TABLE = $40000000;	// RE 3.0

  PFM_ALL = PFM_STARTINDENT or PFM_RIGHTINDENT or PFM_OFFSET or PFM_ALIGNMENT
      or PFM_TABSTOPS    or PFM_NUMBERING or PFM_OFFSETINDENT or PFM_RTLPARA;

  PFM_EFFECTS = PFM_RTLPARA or PFM_KEEP or PFM_KEEPNEXT or PFM_TABLE
					or PFM_PAGEBREAKBEFORE or PFM_NOLINENUMBER
					or PFM_NOWIDOWCONTROL or PFM_DONOTHYPHEN or PFM_SIDEBYSIDE
					or PFM_TABLE or PFM_TABLEROWDELIMITER;

  PFM_ALL2 = PFM_ALL or PFM_EFFECTS or PFM_SPACEBEFORE or PFM_SPACEAFTER
    	or PFM_LINESPACING or PFM_STYLE or PFM_SHADING or PFM_BORDER
			or PFM_NUMBERINGTAB or PFM_NUMBERINGSTART or PFM_NUMBERINGSTYLE;

  EM_EXLINEFROMCHAR	=	WM_USER + 54;
  EM_GETPARAFORMAT = WM_USER + 61;
  EM_SETPARAFORMAT = WM_USER + 71;
  EM_PASTESPECIAL = WM_USER + 64;
  EM_STREAMIN =	WM_USER + 73;
  EM_STREAMOUT = WM_USER + 74;
  EM_GETSCROLLPOS =	WM_USER + 221;
  EM_SETSCROLLPOS =	WM_USER + 222;

  SF_TEXT = $0001;
  SF_RTF = $0002;
  SFF_SELECTION	= $8000;

type
  TGeoInfo = class
    sGUID: string;
    nId: Integer;
    nOffset: Integer;
    jsGeo: TJSONObject;
    jsAlpha: TJSONObject;
    infoNodes: TObjectList;
    nCurrentInfoNode: Integer;
    constructor Create(_sGUID: string);
    destructor Destroy; override;
  end;

  TBookTreeNodeData = class
    m_jsObject: TJSONObject;
    m_nStartPos: Integer;
    m_nEndPos: Integer;
    m_bHighlighted: Boolean;
    m_bFilled: Boolean;
    m_aConnectedGeo: array of Integer;
    constructor Create(jsObject: TJSONObject);
    destructor Destroy; override;
  end;

  EDITSTREAMCALLBACK = function(dwCookie: PDWORD; pbBuff: PByte; cb: Longint; pcb: PLongint): DWORD; stdcall;
  EDITSTREAM = record
    dwCookie: PDWORD;
    dwError: DWORD;
    pfnCallback: EDITSTREAMCALLBACK;
  end;

  PARAFORMAT2 = record
    cbSize: UINT;
    dwMask: DWORD;
    wNumbering: WORD;
    wReserved: WORD;
//    wEffects: WORD;
    dxStartIndent: Longint;
    dxRightIndent: Longint;
    dxOffset: Longint;
    wAlignment: WORD;
    cTabCount: SHORT;
    rgxTabs: array[0..MAX_TAB_STOPS - 1] of Longint;
    dySpaceBefore: Longint; // Vertical spacing before para
    dySpaceAfter: Longint;	// Vertical spacing after para
    dyLineSpacing: Longint;	// Line spacing depending on Rule
    sStyle: SHORT;          // Style handle
    bLineSpacingRule: BYTE; // Rule for line spacing (see tom.doc)
    bOutlineLevel: BYTE;  	// Outline Level
    wShadingWeight: WORD;   // Shading in hundredths of a per cent
    wShadingStyle: WORD;    // Byte 0: style, nib 2: cfpat, 3: cbpat
    wNumberingStart: WORD;  // Starting value for numbering
    wNumberingStyle: WORD;  // Alignment, Roman/Arabic, (), ), ., etc.
    wNumberingTab: WORD;    // Space bet 1st indent and 1st-line text
    wBorderSpace: WORD;     // Border-text spaces (nbl/bdr in pts)
    wBorderWidth: WORD;     // Pen widths (nbl/bdr in half twips)
    wBorders: WORD;         // Border styles (nibble/border)
  end;

  TExportType = (etHTML, etDOC, etPDF);

  TDisplayCodePair = record
    sCode: string;
    sDisplayCode: string;
  end;

  TDisplayCodePairs = array of TDisplayCodePair;
  IntArray = array of Integer;

  TLetterCase = (lcNone, lcUpperCase, lcLowerCase, lcFirstUpper);

  TMyTextSettings = class
    alignment: TAlignment;
    firstIndent: Longint;
    leftIndent: Longint;
    rightIndent: Longint;
    numbering: TNumberingStyle;
    tabs: IntArray;
    font: TFont;
    letterCase: TLetterCase;
    constructor Create;
    destructor Destroy; override;
    procedure Assign(other: TMyTextSettings);
  end;

  TStyledRange = class
    font: TFont;
    startPos, endPos: Integer;
    tag: string;
    constructor Create; overload;
    constructor Create(_startPos, _endPos: Integer; _tag: string; _font: TFont); overload;
    constructor Create(other: TStyledRange); overload;
    destructor Destroy; override;
  end;

  TRichSettings = class
    textSettings: TMyTextSettings;
    styleRanges: TObjectList;
    constructor Create; overload;
    constructor Create(_textSettings: TMyTextSettings; _styleRanges: TObjectList); overload;
    destructor Destroy; override;
  end;

  TRichImageType = (ritText, ritPicture);
  TRichImage = class
    m_RichImageType: TRichImageType;
    m_RichImageHandle: HGLOBAL;
    constructor Create(richImageType: TRichImageType; richImageHandle: HGLOBAL);
    destructor Destroy; override;
  end;

  TBookNodeInfoList = class(TIMyObjectList)
    function GetKeyByIndex(index: Integer): Integer; override;
    function GetNodeByStartPos(nStartPos: Integer): TTreeNode;
  end;

  TGeoInfoList = class(TMyObjectList)
    function GetKeyByIndex(index: Integer): string; override;
  end;

  TBookNodeList = class(TMyObjectList)
    function GetKeyByIndex(index: Integer): string; override;
  end;

  TMyCouchDBClientForm = class(TForm)
    ActionManager1: TActionManager;
    ActionMainMenuBar1: TActionMainMenuBar;
    ActionToolBar1: TActionToolBar;
    FileExit1: TFileExit;
    StatusBar1: TStatusBar;
    ImageList1: TImageList;
    LoadJSONAction: TAction;
    BooksAction: TAction;
    QueryAction: TAction;
    Panel1: TPanel;
    Panel2: TPanel;
    tvBooks: TTreeView;
    Splitter1: TSplitter;
    Splitter3: TSplitter;
    ShowPictureAction: TAction;
    AbUnZipper1: TAbUnZipper;
    AbZipper1: TAbZipper;
    AboutAction: TAction;
    MapOtionsAction: TAction;
//    richDocument: TRichEdit;
    ShowMapAction: TAction;
    CompressDBAction: TAction;
    ShowConnectedGeoAction: TAction;
    Panel3: TPanel;
    lbxConnectedGeo: TListBox;
    Panel4: TPanel;
    pnOneOfConnectedInfo: TPanel;
    udConnectedInfo: TUpDown;
    Label1: TLabel;
    Panel5: TPanel;
    Panel6: TPanel;
    memoContent: TMemo;
    Splitter2: TSplitter;
    memoGeo: TMemo;
    Splitter5: TSplitter;
//    DmxActiveX1: TDmxActiveX;
    SelectGeoAction: TAction;
    ShowHideJSONWindowsAction: TAction;
    ConnectionParamsAction: TAction;
    DeleteBookAction: TAction;
    Label2: TLabel;
    udConnectedGeo: TUpDown;
    pnOneOfConnectedGeo: TPanel;
    XMLDocument1: TXMLDocument;
    ExportToXMLAction: TAction;
    SaveDialog1: TSaveDialog;
    ExportToGeoJSONAction: TAction;
    chbxSatelliteOn: TCheckBox;
    SelectCacheFolderAction: TAction;
    ShowBookInBrowserAction: TAction;
    Splitter6: TSplitter;
    wbBook: TWebBrowser;
    ExportToHTMLAction: TAction;
    ExportToDOCAction: TAction;
    ExportToPDFAction: TAction;
    DmxActiveX1: TDmxActiveX;
    procedure FormCreate(Sender: TObject);
    procedure tvBooksChange(Sender: TObject; Node: TTreeNode);
    procedure tvBooksExpanding(Sender: TObject; Node: TTreeNode;
      var AllowExpansion: Boolean);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure LoadJSONActionExecute(Sender: TObject);
    procedure BooksActionExecute(Sender: TObject);
//    procedure ShowBookActionExecute(Sender: TObject);
    procedure QueryActionExecute(Sender: TObject);
    procedure ClearLogActionExecute(Sender: TObject);
    procedure ShowPictureActionExecute(Sender: TObject);
//    procedure SaveRichDisplayActionExecute(Sender: TObject);
//    procedure ShowAttachmentActionExecute(Sender: TObject);
    procedure AboutActionExecute(Sender: TObject);
    procedure MapOtionsActionExecute(Sender: TObject);
    procedure ShowMapActionExecute(Sender: TObject);
    procedure CompressDBActionExecute(Sender: TObject);
    procedure ShowConnectedGeoActionExecute(Sender: TObject);
    procedure lbxConnectedGeoClick(Sender: TObject);
    procedure lbxConnectedGeoKeyPress(Sender: TObject; var Key: Char);
//    procedure tvBooksChanging(Sender: TObject; Node: TTreeNode;
//      var AllowChange: Boolean);
    procedure udConnectedInfoClick(Sender: TObject; Button: TUDBtnType);
    procedure SelectGeoActionExecute(Sender: TObject);
    procedure DmxActiveX1Occupe(ASender: TObject; offs, id, Code,
      Loc: Integer; const Name: WideString);
    procedure ShowHideJSONWindowsActionExecute(Sender: TObject);
//    procedure richDocumentMouseDown(Sender: TObject; Button: TMouseButton;
//      Shift: TShiftState; X, Y: Integer);
    procedure ConnectionParamsActionExecute(Sender: TObject);
    procedure DeleteBookActionExecute(Sender: TObject);
    procedure FormMouseWheelDown(Sender: TObject; Shift: TShiftState;
      MousePos: TPoint; var Handled: Boolean);
    procedure FormMouseWheelUp(Sender: TObject; Shift: TShiftState;
      MousePos: TPoint; var Handled: Boolean);
    procedure udConnectedGeoClick(Sender: TObject; Button: TUDBtnType);
    procedure ExportToXMLActionExecute(Sender: TObject);
    procedure ExportToGeoJSONActionExecute(Sender: TObject);
    procedure richDocumentKeyPress(Sender: TObject; var Key: Char);
    procedure lbxConnectedGeoKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure richDocumentKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure chbxSatelliteOnClick(Sender: TObject);
    procedure SelectCacheFolderActionExecute(Sender: TObject);
    procedure lbxConnectedGeoDrawItem(Control: TWinControl; Index: Integer;
      Rect: TRect; State: TOwnerDrawState);
    procedure ShowBookInBrowserActionExecute(Sender: TObject);
    procedure ExportToHTMLActionExecute(Sender: TObject);
    procedure ExportToDOCActionExecute(Sender: TObject);
    procedure ExportToPDFActionExecute(Sender: TObject);
//    procedure ShowAlphaActionExecute(Sender: TObject);
  private
    m_bBookHTMLReady: Boolean;
    m_couchDB: TCouchDB;
    m_catalogue: TS101Catalogue;
    m_jsDocStyles: TJSONObject;
    m_nShift: Integer;
//    m_nClipboardRTF: Integer;
//    m_RichImages: TObjectList;
//    m_bBuildDocAttachment: Boolean;
    m_sMapFile: string;
    m_sAdmNo: string;
    m_sBookCode: string;
    m_ParentDisplayedNode: TTreeNode;
    m_bScrollToHighlight: Boolean;
    m_nFirstVisibleLineWhenMouseDown: Integer;
    m_BookNodeInfoList: TBookNodeInfoList;
    m_BookNodes: TBookNodeList;
    m_sCacheDir: string;
    m_sSasChart: string;
    m_sClassifier: string;
    m_bWasTableRow: Boolean;
    m_bIsParentTableRow: Boolean;
    m_sHighlightedID: string;
    m_EventHandler: THTMLEvent;
    function InsertFeatureCollectionInDM(jsFeatureCollection: TJSONObject;
        sMapName: string; var sError: string): Boolean;
    function GetDisplayCode(sCode: string; displayCodePairs: TDisplayCodePairs): string;
//    procedure RichDisplay(node: TTreeNode; bClear: Boolean = True);
//    procedure RichDisplay2(node: TTreeNode; bClear: Boolean = True);
//    procedure DisplayNestedDocuments(node: TTreeNode);
    function ReadDocStyles(sFileName: string; var sError: string): Boolean;
//    function GetRichText(jsDocument: TJSONObject; node: TTreeNode; nDisplayIndex: Integer;
//        sContext: string; var ssRichText: TStrings; bAddEmbracingRange: Boolean = False): Boolean;
//    function GetRichText2(jsDocument: TJSONObject; node: TTreeNode; nDisplayIndex: Integer;
//        sContext: string; var ssRichText: TStrings; bAddEmbracingRange: Boolean = False): Boolean;
    function GetTextSettings(jsDocument: TJSONObject; displayIndex: Integer; sContext: string;
        textSettings: TMyTextSettings): Boolean;
    function ApplyTextSettings(textSettings: TMyTextSettings; paraAttr: TParaAttributes;
        textAttr: TTextAttributes): Boolean;
    function GetDisplayIndexByContext(jsDocument: TJSONObject; sContext: string): Integer;
    function GetDocType(jsDocument: TJSONObject): string; overload;
    function GetDocType(sCode: string): string; overload;
    function GetDocContext(node: TTreeNode): string;
    function GetDisplayCount(jsDocument: TJSONObject): Integer;
    function GetDisplayValue(jsDocument: TJSONObject; sAttribute: string;
        sDateTimeFormat: string = ''): string; overload;
    function GetDisplayValue(jsDocument: TJSONObject; index: Integer): string; overload;
    function GetTreeNodeDisplayValue(jsDocument: TJSONObject): string;
//  function StripStyleTags(var sText: string; baseFont: TFont; ranges: TObjectList): Boolean;
    function GetTextExtent(sText: string; textSettings: TMyTextSettings;
        styleRanges: TObjectList; canvas: TControlCanvas): TSize;
//    function ShowAttachment(jsDocument: TJSONObject): Boolean;
    function GetPictureName(jsDocument: TJSONObject): string;
    function LoadPicture(jsDocument: TJSONObject; ps: TStream): string;
    function GetAdmNo: string;
    function GetConnectedGeoObjects(node: TTreeNode; jsDocument: TJSONObject;
        ssConnectedGeoObjects: TStrings; jlAlphaObjects: TJSONArray): Boolean; overload;
    function GetConnectedGeoObjects(node: TTreeNode;
        ssConnectedGeoObjects: TStrings; jlAlphaObjects: TJSONArray): Boolean; overload;
    procedure EnablingActions(bEnable: Boolean);
    procedure ClearCurrentBook;
//  procedure SwitchHighlightPara(node: TTreeNode; bSwitchOn: Boolean);
    function IsAncestorOfThisNode(testNode, thisNode: TTreeNode): Boolean;
    function GetBookCode(node: TTreeNode): string;
    function LoadBookNode(node: TTreeNode): Boolean;
    procedure ClearBookNode(node: TTreeNode; bWithYourself: Boolean);
    function FillBookNode(node: TTreeNode; keyDocPairs: TKeyDocPairs): Boolean;
    procedure ClearGeoRefsInNodes(node: TTreeNode);
    procedure UpdateInfoAndGeoCounters;
    function IsConditionMet(jsDocument, jsDisplay: TJSONObject): Boolean;
    function GetAttrValue(jsDocument: TJSONObject; sAttribute: string;
        sDateTimeFormat: string = '';  bSubstituteEnums: Boolean = True): string;
//    procedure ExportNestedDocumentsToHTML(node: TTreeNode; var sHTMLContent: string);
    procedure ExportNestedDocumentsToHTML(node: TTreeNode; ssHTMLContent: TStringStream);
    procedure ExportDocumentToHTML(node: TTreeNode; var sHTMLContent: string; sFieldWidth: string);
    procedure OnHTMLEvent(EventObject: IHTMLEventObj; EventType: string);
    function SelectExportFile(exportType: TExportType; defaultFileName: string): string;
    function ExportTo(exportType: TExportType; defaultFileName: string): Boolean;
  public
    m_bOK: Boolean;
    m_ConnectedGeoObjects: TGeoInfoList;
  end;

  TConstArray = array of TVarRec;

procedure FinalizeVarRec(var Item: TVarRec);
procedure FinalizeVarRecArray(var Arr: TConstArray);
function CompareLeftBoundary(item1, item2: Pointer): Integer;
procedure CopyXdmxIni;

function dm_Recolor(Path: PAnsiChar): Integer; stdcall;

var
  MyCouchDBClientForm: TMyCouchDBClientForm;

implementation

{$R *.dfm}

var
  fLog: TextFile;

function dm_Recolor(Path: PAnsiChar): Integer; external 'dm_util.dll';

//////////////////////////////////////////////////////////////////////

function MyUnicodeToUtf8(Dest: PAnsiChar; MaxDestBytes: Cardinal; Source: PWideChar; SourceChars: Cardinal): Cardinal;
begin
  Result := 0;
  if Source = nil then Exit;
  if Dest <> nil then
  begin
    Result := Cardinal(LocaleCharsFromUnicode(CP_UTF8, 0, Source, Integer(SourceChars), Dest, Integer(MaxDestBytes), nil, nil));
    if (Result > 0) and (Result <= MaxDestBytes) then
    begin
      if (SourceChars = Cardinal(-1)) and (Dest[Result -1] = #0) then Exit;

      if Result = MaxDestBytes then
      begin
        while (Result > 1) and (Byte(Dest[Result - 1]) > $7F) and (Byte(Dest[Result - 1]) and $80 <> 0) and (Byte(Dest[Result - 1]) and $C0 <> $C0) do
          Dec(Result);
      end else
        Inc(Result);
      Dest[Result - 1] := #0;
    end;
  end else
    Result := Cardinal(LocaleCharsFromUnicode(CP_UTF8, 0, Source, Integer(SourceChars), nil, 0, nil, nil));
end;

type
  //UTF8String = type AnsiString(65001);
  UTF8String = AnsiString;

  // For System.pas internal use only.
  // Note, this type is duplicated in getmem.inc for diagnostic purposes. Keep in sync.
  PStrRec = ^StrRec;
  StrRec = packed record
  {$IF defined(CPUX64)}
    _Padding: LongInt; // Make 16 byte align for payload..
  {$ENDIF}
    codePage: Word;
    elemSize: Word;
    refCnt: Longint;
    length: Longint;
  end;

function MyUtf8Encode(const WS: WideString): RawByteString;
var
  L: Integer;
  Temp: UTF8String;
begin
  Result := '';
  if WS = '' then Exit;
  L := Length(WS);
  SetLength(Temp, L * 3); // SetLength includes space for null terminator

  L := MyUnicodeToUtf8(PAnsiChar(Temp), Length(Temp) + 1, PWideChar(WS), L);
  if L > 0 then
    SetLength(Temp, L - 1)
  else
    Temp := '';
  Result := Temp;
  //if Result <> '' then
  //  PStrRec(PByte(Result) - SizeOf(StrRec)).codePage := CP_UTF8;
end;

//////////////////////////////////////////////////////////////////////

function TBookNodeList.GetKeyByIndex(index: Integer): string;
var
  node: TTreeNode;
  nodeData: TBookTreeNodeData;
begin
  Result := '';
  if (index < 0) or (index >= Count) or (Items[index] = nil) then
    Exit;
  node := Items[index] as TTreeNode;
  if not Assigned(node) then
    Exit;
  nodeData := TBookTreeNodeData(node.Data);
  if not Assigned(nodeData) or not Assigned(nodeData.m_jsObject) then
    Exit;
  if not Assigned(nodeData.m_jsObject.Values['_id']) then
    Exit;
  Result := nodeData.m_jsObject.Values['_id'].Value;
end;

function CompareBookNodes(Item1, Item2: Pointer): Integer;
var
  node1, node2: TTreeNode;
  nodeData1, nodeData2: TBookTreeNodeData;
  sID1, sID2: string;
begin
  Result := 0;
  node1 := TTreeNode(Item1);
  node2 := TTreeNode(Item2);
  if not Assigned(node1) or not Assigned(node2) then
    Exit;
  nodeData1 := TBookTreeNodeData(node1.Data);
  nodeData2 := TBookTreeNodeData(node2.Data);
  if not Assigned(nodeData1) or not Assigned(nodeData2) then
    Exit;
  if not Assigned(nodeData1.m_jsObject) or not Assigned(nodeData2.m_jsObject) then
    Exit;
  if not Assigned(nodeData1.m_jsObject.Values['_id']) or not Assigned(nodeData2.m_jsObject.Values['_id']) then
    Exit;
  sID1 := nodeData1.m_jsObject.Values['_id'].Value;
  sID2 := nodeData2.m_jsObject.Values['_id'].Value;
  Result := CompareStr(sID1, sID2);
end;

function TGeoInfoList.GetKeyByIndex(index: Integer): string;
var
  geoInfo: TGeoInfo;
begin
  Result := '';
  if (index < 0) or (index >= Count) or (Items[index] = nil) then
    Exit;
  geoInfo := Items[index] as TGeoInfo;
  Result := geoInfo.sGUID;
end;

function CompareGeoInfo(Item1, Item2: Pointer): Integer;
var
  geoInfo1, geoInfo2: TGeoInfo;
begin
  geoInfo1 := TGeoInfo(Item1);
  geoInfo2 := TGeoInfo(Item2);
  Result := CompareStr(geoInfo1.sGUID, geoInfo2.sGUID);
end;

function TBookNodeInfoList.GetKeyByIndex(index: Integer): Integer;
var
  node: TTreeNode;
  nodeData: TBookTreeNodeData;
begin
  Result := -1;
  if (index < 0) or (index >= Count) or (Items[index] = nil) then
    Exit;
  node := Items[index] as TTreeNode;
  nodeData := TBookTreeNodeData(node.Data);
  if nodeData = nil then
    Exit;
  Result := nodeData.m_nStartPos;
end;

function TBookNodeInfoList.GetNodeByStartPos(nStartPos: Integer): TTreeNode;
var
  index: Integer;
begin
  Result := nil;
  index := GetIndexByKey(nStartPos);
  if index < 0 then
    Exit;
  Result := TTreeNode(Items[index]);
end;

function CompareNodePos(Item1, Item2: Pointer): Integer;
var
  node1, node2: TTreeNode;
  nodeData1, nodeData2: TBookTreeNodeData;
begin
  node1 := TTreeNode(Item1);
  node2 := TTreeNode(Item2);
  nodeData1 := TBookTreeNodeData(node1.Data);
  nodeData2 := TBookTreeNodeData(node2.Data);
  if (nodeData1 = nil) or (nodeData2 = nil) then
    raise Exception.Create('Отсутствуют данные у элемента древовидного списка');
  if nodeData1.m_nStartPos > nodeData2.m_nStartPos then
    Result := 1
  else if nodeData1.m_nStartPos < nodeData2.m_nStartPos then
    Result := -1
  else
    Result := 0;
end;

constructor TBookTreeNodeData.Create(jsObject: TJSONObject);
begin
  m_jsObject := jsObject;
  m_nStartPos := -1;
  m_nEndPos := -1;
  m_bHighlighted := False;
  m_bFilled := False;
  SetLength(m_aConnectedGeo, 0);
end;

destructor TBookTreeNodeData.Destroy;
begin
  m_jsObject.Free;
  SetLength(m_aConnectedGeo, 0);
end;

procedure CopyXdmxIni;
var
  sAppDataFolder, srcFile, destFile: string;
begin
  sAppDataFolder := GetAppDataFolder;
  srcFile := sAppDataFolder + 'MyCouchDBClient\Xdmx.ini';
  destFile := sAppDataFolder + 'dmw\ini\Xdmx.ini';
  if not FileExists(destFile) then
    if CopyFile(PChar(srcFile), PChar(destFile), False) = LongBool(0) then
      MessageDlg(Format('Ошибка %d при копировании файла Xdmx.ini', [GetLastError]), mtError, [mbOK], 0);
end;

constructor TRichImage.Create(richImageType: TRichImageType; richImageHandle: HGLOBAL);
begin
  m_RichImageType := richImageType;
  m_RichImageHandle := richImageHandle;
end;

destructor TRichImage.Destroy;
begin
  if m_RichImageHandle <> 0 then begin
    GlobalFree(m_RichImageHandle);
    m_RichImageHandle := 0;
  end;
end;

constructor TRichSettings.Create;
begin
  textSettings := TMyTextSettings.Create;
  styleRanges := TObjectList.Create;
end;

constructor TRichSettings.Create(_textSettings: TMyTextSettings; _styleRanges: TObjectList);
begin
  textSettings := TMyTextSettings.Create;
  textSettings.Assign(_textSettings);
  styleRanges := _styleRanges;
end;

destructor TRichSettings.Destroy;
begin
  styleRanges.Free;
  textSettings.Free;
end;

function CompareLeftBoundary(item1, item2: Pointer): Integer;
var
  range1, range2: TStyledRange;
begin
  Result := 0;
  range1 := TStyledRange(item1);
  range2 := TStyledRange(item2);
  if range1.startPos < range2.startPos then
    Result := -1
  else if range1.startPos > range2.startPos then
    Result := 1;
end;

constructor TStyledRange.Create;
begin
  font := TFont.Create;
  startPos := 0;
  endPos := 0;
  tag := '';
end;

constructor TStyledRange.Create(_startPos, _endPos: Integer; _tag: string; _font: TFont);
begin
  startPos := _startPos;
  endPos := _endPos;
  tag := _tag;
  font := TFont.Create;
  font.Assign(_font);
end;

constructor TStyledRange.Create(other: TStyledRange);
begin
  startPos := other.startPos;
  endPos := other.endPos;
  tag := other.tag;
  font := TFont.Create;
  font.Assign(other.font);
end;

destructor TStyledRange.Destroy;
begin
  font.Free;
  tag := '';
end;

constructor TMyTextSettings.Create;
begin
  alignment := taLeftJustify;
  firstIndent := 0;
  leftIndent := 0;
  rightIndent := 0;
  numbering := nsNone;
  SetLength(tabs, 0);
  font := TFont.Create;
  font.Charset := ANSI_CHARSET;
  font.Color := $00000000;
  font.Name := 'Arial';
  font.Pitch := fpDefault;
  font.Size := 10;
  font.Style := [];
  letterCase := lcNone;
end;

destructor TMyTextSettings.Destroy;
begin
  font.Free;
end;

procedure TMyTextSettings.Assign(other: TMyTextSettings);
var
  i: Integer;
begin
  alignment := other.alignment;
  firstIndent := other.firstIndent;
  leftIndent := other.leftIndent;
  rightIndent := other.rightIndent;
  numbering := other.numbering;
  SetLength(tabs, Length(other.tabs));
  for i := 0 to Length(tabs) - 1 do
    tabs[i] := other.tabs[i];
  font.Assign(other.font);
  letterCase := other.letterCase;
end;

// use this function on copied TVarRecs only!
procedure FinalizeVarRec(var Item: TVarRec);
begin
  case Item.VType of
    vtExtended:
      Dispose(Item.VExtended);
    vtString:
      Dispose(Item.VString);
    vtPChar:
      StrDispose(Item.VPChar);
    vtPWideChar:
      FreeMem(Item.VPWideChar);
    vtAnsiString:
      AnsiString(Item.VAnsiString) := '';
    vtCurrency:
      Dispose(Item.VCurrency);
    vtVariant:
      Dispose(Item.VVariant);
    vtInterface:
      IInterface(Item.VInterface) := nil;
    vtWideString:
      WideString(Item.VWideString) := '';
    vtInt64:
      Dispose(Item.VInt64);
  end;
  Item.VInteger := 0;
end;

// A TConstArray contains TVarRecs that must be finalized. This function
// does that for all items in the array.
procedure FinalizeVarRecArray(var Arr: TConstArray);
var
  I: Integer;
begin
  for I := Low(Arr) to High(Arr) do
    FinalizeVarRec(Arr[I]);
  Arr := nil;
end;

function DoesSubContextMatch(sSubContext, sFullContext: string): Boolean;
var
  dotsPos: Integer;
  sSuffix, sPrefix, sUpToSuffix: string;
begin
  Result := False;
  dotsPos := Pos('/../', sSubContext);
  if dotsPos > 0 then begin
    sSuffix := AnsiRightStr(sSubContext, Length(sSubContext) - dotsPos - 3);
    if not AnsiEndsStr(sSuffix, sFullContext) then
      Exit;
    sUpToSuffix := LeftStr(sFullContext, Length(sFullContext) - Length(sSuffix));
    sPrefix := LeftStr(sSubContext, dotsPos - 1);
    Result := AnsiContainsStr(sUpToSuffix, sPrefix)
  end
  else
    Result := AnsiEndsStr(sSubContext, sFullContext);
end;

const typesInPair: array[0..1] of string = ('string', 'string');

procedure TMyCouchDBClientForm.FormCreate(Sender: TObject);
var
  sExeFolder, sMyDataFolder, sCatalogueFile, sLogFile, sDocStylesFile: string;
  sServer, sBooksDB, sGeoDB, sError: string;
  iniFile: TIniFile;
  bOK: Boolean;
begin
  m_bOK := True;
  sExeFolder := ExtractFilePath(Application.ExeName);
  sMyDataFolder := GetAppDataFolder + 'MyCouchDBClient\';
  sCatalogueFile := sExeFolder + 'S100_Catalogue.json';
  sLogFile := sMyDataFolder + 'CouchDBClient.log';
  m_catalogue := TS101Catalogue.Create;
  if not m_catalogue.ReadFromJSON(sCatalogueFile, sLogFile) then begin
    MessageDlg(Format('Не удалось загрузить файл каталога %s', [sCatalogueFile]),
        mtError, [mbOK], 0);
    m_bOK := False;
    Exit;
  end;
  sDocStylesFile := sExeFolder + 'doc_styles.json';
  if not ReadDocStyles(sDocStylesFile, sError) then begin
    MessageDlg(Format('Ошибка при загрузке файла "%s": "%s"', [sDocStylesFile, sError]),
        mtError, [mbOK], 0);
    m_bOK := False;
    Exit;
  end;
  iniFile := TIniFile.Create(sMyDataFolder + 'CouchDBClient.ini');
  sServer := iniFile.ReadString('Params', 'CouchDBServer', 'admin:admin@127.0.0.1:5984');
  sBooksDB := iniFile.ReadString('Params', 'BooksDBName', 'books');
  sGeoDB := iniFile.ReadString('Params', 'GeoDBName', 'geo');
  m_sCacheDir := iniFile.ReadString('Params', 'CacheDir', '');
  m_sSasChart := iniFile.ReadString('Params', 'SasChart', 'sat');
  m_sClassifier := iniFile.ReadString('Params', 'Classifier', 's100');
  chbxSatelliteOn.Checked := iniFile.ReadBool('Params', 'SatelliteOn', False);
  iniFile.Free;
  m_couchDB := TCouchDB.Create(sServer, sBooksDB, sGeoDB);
  bOK := False;
  if m_couchDB.IsOK then
    bOK := True
  else begin
    if m_couchDB.m_nResultCode = 404 then begin
      if ((sBooksDB = 'books') and (sGeoDB = 'geo')) or
          (MessageDlg(Format('База (%s, %s) не существует. Создать?',
          [m_couchDB.m_sBooksDBName, m_couchDB.m_sGeoDBName]),
          mtConfirmation, [mbYes, mbNo], 0) = mrYes) then begin
        if m_couchDB.CreateNewBooksAndGeoDB(m_couchDB.m_sBooksDBName,
            m_couchDB.m_sGeoDBName, sExeFolder) then
          bOK := True
        else
          MessageDlg(m_couchDB.m_sResultString, mtError, [mbOK], 0);
      end;
    end
    else
      MessageDlg(m_couchDB.m_sResultString, mtError, [mbOK], 0);
  end;
  m_BookNodeInfoList := TBookNodeInfoList.Create(False);
  m_BookNodes := TBookNodeList.Create;
//  m_nClipboardRTF := RegisterClipboardFormat('Rich Text Format');
//  m_RichImages := TObjectList.Create;
//  m_bBuildDocAttachment := False;
  DmxActiveX1.Project := sMyDataFolder + 'geo.prj';
  m_ConnectedGeoObjects := TGeoInfoList.Create;
  Panel6.Height := 0;
  m_bScrollToHighlight := True;
  SetSpaceDir(PAnsiChar(AnsiString(AnsiReplaceStr(AnsiString(GetBinDir), '\bin', ''))));
  if bOK then
    BooksActionExecute(Self);
/////////////////////////////////////////////////////////////////////
  AssignFile(fLog, sLogFile);
  Rewrite(fLog);
/////////////////////////////////////////////////////////////////////
end;

procedure TMyCouchDBClientForm.tvBooksChange(Sender: TObject; Node: TTreeNode);
var
  i: Integer;
  sContent, sParentDocType, sParentCode: string;
  sAdmNo: string;
  jsDocument: TJSONObject;
  bClear: Boolean;
  nodeData: TBookTreeNodeData;
  geoInfo: TGeoInfo;
  bFound, bGeoItemChanged: Boolean;
  htmlDoc2: IHTMLDocument2;
  htmlDoc3: IHTMLDocument3;
  htmlElem: IHTMLElement;
  htmlElem2: IHTMLElement2;
  htmlRect: IHTMLRect;
  currentNode: TTreeNode;
begin
  bClear := True;
  bGeoItemChanged := False;
  try
    sAdmNo := '';
    if Node = nil then
      Exit;
    if Node.Data = nil then
      Exit;
//    if (m_ParentDisplayedNode = nil) or IsAncestorOfThisNode(m_ParentDisplayedNode, Node) then
//      SwitchHighlightPara(Node, True);
    nodeData := TBookTreeNodeData(Node.Data);
    jsDocument := nodeData.m_jsObject;
    sParentDocType := '';
    if (Node.Parent <> nil) and (Node.Parent.Data <> nil) then begin
      sParentCode := TBookTreeNodeData(Node.Parent.Data).m_jsObject.Values['code'].Value;
      sParentDocType := GetDocType(sParentCode);
    end;
    currentNode := Node;
    if (wbBook.Document <> nil) and (sParentDocType <> 'tableRow') then begin
      htmlDoc3 := wbBook.Document as IHTMLDocument3;
      if m_sHighlightedID <> '' then begin
        htmlElem := htmlDoc3.getElementById(m_sHighlightedID) as IHTMLElement;
        htmlElem.style.backgroundColor := $FFFFFF;
      end;
      htmlElem := htmlDoc3.getElementById(jsDocument.Values['_id'].Value) as IHTMLElement;
      // Если у элемента оглавления нет связанного абзаца, ищется его первый дочерний
      // элемент на любом уровне вложенности, имеющий связанный абзац
      while htmlElem = nil do begin
        currentNode := currentNode.getFirstChild;
        if (currentNode = nil) or (currentNode.Data = nil) then
          System.Break;
        nodeData := TBookTreeNodeData(currentNode.Data);
        jsDocument := nodeData.m_jsObject;
        htmlElem := htmlDoc3.getElementById(jsDocument.Values['_id'].Value) as IHTMLElement;
      end;
      if htmlElem <> nil then begin
        htmlElem.style.backgroundColor := $FFFF00;
        htmlElem2 := htmlElem as IHTMLElement2;
        htmlRect := htmlElem2.getBoundingClientRect;
        htmlDoc2 := wbBook.Document as IHTMLDocument2;
        if m_bScrollToHighlight then
          htmlDoc2.parentWindow.scrollBy(0, htmlRect.top - 100);
        m_sHighlightedID := jsDocument.Values['_id'].Value;
      end;
    end;
////////////////////////////////////////////////////////////////
    memoContent.Clear;
//    sContent := jsDocument.ToJSON;
//    memoContent.Lines.Add(UTF8ToString(sContent));
    sContent := jsDocument.ToString;
    memoContent.Lines.Add(sContent);
    memoContent.Perform(EM_LINESCROLL, WPARAM(0), lParam(-memoContent.Lines.Count));
////////////////////////////////////////////////////////////////
    sAdmNo := AnsiLeftStr(jsDocument.Values['_id'].Value, 4);
    bClear := sAdmNo <> m_sAdmNo;
    // Если текущий геообъект не связан с выбранным инфообъектом, выбираем первый
    // связанный с ним геообъект. В любом случае устанавливаем новое состояние
    // панели промотки геообъектов.
    if (lbxConnectedGeo.Count > 0) and not bClear and (sAdmNo <> '') then begin
      bFound := False;
      for i := 0 to Length(nodeData.m_aConnectedGeo) - 1 do
        if nodeData.m_aConnectedGeo[i] = lbxConnectedGeo.ItemIndex then begin
          bFound := True;
          System.Break;
        end;
      if not bFound then begin
        if Length(nodeData.m_aConnectedGeo) > 0 then
          lbxConnectedGeo.ItemIndex := nodeData.m_aConnectedGeo[0]
        else
          lbxConnectedGeo.ItemIndex := -1;
        bGeoItemChanged := True;
      end;
      if lbxConnectedGeo.ItemIndex >= 0 then begin
        geoInfo := lbxConnectedGeo.Items.Objects[lbxConnectedGeo.ItemIndex] as TGeoInfo;
        for i := 0 to geoInfo.infoNodes.Count - 1 do
          if geoInfo.infoNodes[i] = currentNode then begin
            geoInfo.nCurrentInfoNode := i;
            System.Break;
          end;
      end;
    end;
    UpdateInfoAndGeoCounters;
  finally
    if bClear then
      ClearCurrentBook;
    if sAdmNo <> '' then begin
      m_sAdmNo := sAdmNo;
      m_sBookCode := GetBookCode(Node);
    end;
    EnablingActions(True);
    if bGeoItemChanged then
      lbxConnectedGeoClick(Self);
  end;
end;

procedure TMyCouchDBClientForm.tvBooksExpanding(Sender: TObject;
  Node: TTreeNode; var AllowExpansion: Boolean);
var
  sID, sChildID, sChildCode: string;
  jsResponse, jsRow, jsChildrenCountResponse, jsDocument, jsChildDocument: TJSONObject;
  jlRows, jlChildrenCountRows: TJSONArray;
  i: Integer;
  childNode: TTreeNode;
  sDisplayName: string;
begin
  AllowExpansion := False;
  jsResponse := nil;
  if not Node.HasChildren then Exit;
  if Node.Item[0].Text <> 'dummy' then begin
    AllowExpansion := True;
    Exit;
  end;
  Node.DeleteChildren;
  if Node.Data = nil then
    Exit;
  jsDocument := TBookTreeNodeData(Node.Data).m_jsObject;
  if (jsDocument.Values['_id'] = nil) then
    Exit;
  sID := jsDocument.Values['_id'].Value;
  if not m_couchDB.GetChildren(sID) then begin
    MessageDlg(m_couchDB.m_sResultString, mtError, [mbOK], 0);
    Exit;
  end;
  try
    jsResponse := TJSONObject.ParseJSONValue(m_couchDB.m_ssResponse.Text) as TJSONObject;
    //m_couchDB.DecodeResponse;
    if jsResponse = nil then Exit;
    jlRows := jsResponse.Values['rows'] as TJSONArray;
    if jlRows = nil then Exit;
    for i := 0 to jlRows.Count - 1 do begin
      jsRow := jlRows.Items[i] as TJSONObject;
      sChildID := jsRow.Values['id'].Value;
//      jsChildDocument := CreateCopyJS(jsRow.Values['value'], '') as TJSONObject;
      jsChildDocument := CreateCopyJS(jsRow.Values['doc'], '') as TJSONObject;
      sDisplayName := GetTreeNodeDisplayValue(jsChildDocument);
      if sDisplayName = '' then begin
        sChildCode := jsChildDocument.Values['code'].Value;
        sDisplayName := m_catalogue.GetNameByCode(sChildCode);
      end;
      childNode := tvBooks.Items.AddChildObject(Node, sDisplayName, TBookTreeNodeData.Create(jsChildDocument));
      if not m_couchDB.GetChildren(sChildID, True) then begin
        MessageDlg(m_couchDB.m_sResultString, mtError, [mbOK], 0);
        Exit;
      end;
      jsChildrenCountResponse := TJSONObject.ParseJSONValue(m_couchDB.m_ssResponse.Text) as TJSONObject;
      //m_couchDB.DecodeResponse;
      jlChildrenCountRows := jsChildrenCountResponse.Values['rows'] as TJSONArray;
      if jlChildrenCountRows.Count > 0 then
        tvBooks.Items.AddChild(childNode, 'dummy');
      jsChildrenCountResponse.Free;
    end;
    AllowExpansion := True;
  finally
    jsResponse.Free;
  end;
end;

function TMyCouchDBClientForm.GetDisplayCode(sCode: string; displayCodePairs: TDisplayCodePairs): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to Length(displayCodePairs) - 1 do
    if sCode = displayCodePairs[i].sCode then begin
      Result := displayCodePairs[i].sDisplayCode;
      Exit;
    end;
end;

type
  TPos = class
    pos: Integer;
    constructor Create(_pos: Integer);
  end;

constructor TPos.Create(_pos: Integer);
begin
  pos := _pos;
end;

function ComparePos(item1, item2: Pointer): Integer;
var
  pos1, pos2: TPos;
begin
  Result := 0;
  pos1 := TPos(item1);
  pos2 := TPos(item2);
  if pos1.pos < pos2.pos then
    Result := -1
  else if pos1.pos > pos2.pos then
    Result := 1;
end;

procedure ReorderStyleRanges(baseFont: TFont; inRanges, outRanges: TObjectList);
var
  i, j, pos1, pos2: Integer;
  boundaries: TObjectList;
  range: TStyledRange;
  sTag: string;
begin
  outRanges.Clear;
  if (inRanges = nil) or (inRanges.Count = 0) then
    Exit;

  boundaries := TObjectList.Create;
  // Формируем упорядоченный массив левых и правых границ диапазонов
  for i := 0 to inRanges.Count - 1 do begin
    range := TStyledRange(inRanges[i]);
    boundaries.Add(TPos.Create(range.startPos));
    boundaries.Add(TPos.Create(range.endPos));
  end;
  boundaries.Sort(ComparePos);

  // Формируем выходной массив диапазонов, разделенных границами
  // Оставляем только стилизованные диапазоны
  for i := 0 to boundaries.Count - 2 do begin
    pos1 := TPos(boundaries[i]).pos;
    pos2 := TPos(boundaries[i + 1]).pos;
    sTag := '';
    for j := 0 to inRanges.Count - 1 do begin
      range := TStyledRange(inRanges[j]);
      if ((pos1 - range.startPos) * (pos1 - range.endPos) <= 0) and
          ((pos2 - range.startPos) * (pos2 - range.endPos) <= 0) then
        sTag := sTag + range.Tag;
    end;
    if sTag <> '' then begin
      range := TStyledRange.Create(pos1, pos2, sTag, baseFont);
      if Pos('\b', sTag) > 0 then
        range.font.Style := range.font.Style + [fsBold];
      if Pos('\i', sTag) > 0 then
        range.font.Style := range.font.Style + [fsItalic];
      outRanges.Add(range);
    end;
  end;
  boundaries.Free;
end;

const tags: array[0..3] of string = ('\b', '\i', '\e', '\c');

{
function TMyCouchDBClientForm.StripStyleTags(var sText: string; baseFont: TFont;
    ranges: TObjectList): Boolean;
var
  sOutText, sLeft, sRight, sInner, sExtend: string;
  rawRanges: TObjectList;
  rawRange1, rawRange2: TStyledRange;
  beginPos, pos1, pos2, i, j, testPos, nShift: Integer;
begin
  Result := False;
  rawRanges := TObjectList.Create;
  try
    // Формируем сырой массив стилизованных диапазонов
    for i := 0 to 3 do begin
      beginPos := 1;
      while True do begin
        pos1 := PosEx(tags[i], sText, beginPos);
        if pos1 = 0 then
          System.Break;
//        pos2 := PosEx(tags[i] + '-', sText, beginPos);
        pos2 := PosEx(tags[i] + '-', sText, pos1 + 2);
        testPos := PosEx(tags[i], sText, pos1 + 2);
        // Теги должны быть парными и одноименные диапазоны не должны перекрываться
        if (pos2 <= pos1) or (testPos < pos2) then
          Exit;
        rawRange1 := TStyledRange.Create(pos1, pos2, tags[i], baseFont);
        rawRanges.Add(rawRange1);
        beginPos := pos2 + 3;
      end;
    end;
    // Если стилизованных диапазонов нет, выходим, не изменяя строки
    if rawRanges.Count = 0 then begin
      Result := True;
      Exit;
    end;
    // Стилизованные диапазоны не должны частично перекрываться.
    // Возможно лишь полное включение диапазонов.
    for i := 0 to rawRanges.Count - 2 do begin
      rawRange1 := TStyledRange(rawRanges[i]);
      for j := i + 1 to rawRanges.Count - 1 do begin
        rawRange2 := TStyledRange(rawRanges[j]);
        if ((rawRange1.startPos - rawRange2.startPos) * (rawRange1.startPos - rawRange2.endPos) < 0) and
            ((rawRange1.endPos - rawRange2.startPos) * (rawRange1.endPos - rawRange2.endPos) > 0) then
          Exit;
      end;
    end;
    // Диапазон разрядки не может включать другие диапазоны
    for i := 0 to rawRanges.Count - 1 do begin
      rawRange1 := TStyledRange(rawRanges[i]);
      if rawRange1.tag <> '\e' then
        Continue;
      for j := 0 to rawRanges.Count - 1 do
        if i <> j then begin
          rawRange2 := TStyledRange(rawRanges[j]);
          if ((rawRange2.startPos - rawRange1.startPos) * (rawRange2.startPos - rawRange1.endPos) < 0) and
              ((rawRange2.endPos - rawRange1.startPos) * (rawRange2.endPos - rawRange1.endPos) < 0) then
            Exit;
        end;
    end;

    // Удаляем теги и модифицируем границы диапазонов
    sOutText := sText;
    for i := 0 to rawRanges.Count - 1 do begin
      rawRange1 := TStyledRange(rawRanges[i]);
      sLeft := LeftStr(sOutText, rawRange1.startPos - 1);
      sInner := MidStr(sOutText, rawRange1.startPos + 2, rawRange1.endPos - rawRange1.startPos - 2);
      sRight := RightStr(sOutText, Length(sOutText) - rawRange1.endPos - 2);
      nShift := 0;
      if rawRange1.tag = '\e' then begin
        sExtend := sInner[1];
        for j := 2 to Length(sInner) do
          sExtend := sExtend + ' ' + sInner[j];
        nShift := nShift + Length(sInner) - 1;
        sInner := sExtend;
      end;
      sOutText := sLeft + sInner + sRight;
      for j := 0 to rawRanges.Count - 1 do
        if i <> j then begin
          rawRange2 := TStyledRange(rawRanges[j]);
          if rawRange2.startPos > rawRange1.endPos then begin
            rawRange2.startPos := rawRange2.startPos + nShift - 5;
            rawRange2.endPos := rawRange2.endPos + nShift - 5;
          end
          else if rawRange2.startPos > rawRange1.startPos then begin
            rawRange2.startPos := rawRange2.startPos - 2;
            if rawRange2.endPos > rawRange1.endPos then
              rawRange2.endPos := rawRange2.endPos - 5
            else
              rawRange2.endPos := rawRange2.endPos - 2;
          end
          else if rawRange2.endPos > rawRange1.endPos then
            rawRange2.endPos := rawRange2.endPos + nShift - 5
          else if rawRange2.endPos > rawRange1.startPos then
            rawRange2.endPos := rawRange2.endPos - 2;
        end;
      rawRange1.endPos := rawRange1.endPos + nShift - 3;
    end;

    // Удаляем диапазоны разрядки
    for i := rawRanges.Count - 1 downto 0 do begin
      rawRange1 := TStyledRange(rawRanges[i]);
      if rawRange1.tag = '\e' then
        rawRanges.Delete(i);
    end;

    ReorderStyleRanges(baseFont, rawRanges, ranges);

    sText := sOutText;
    Result := True;
  finally
    rawRanges.Free;
  end;
end;

procedure TMyCouchDBClientForm.RichDisplay2(node: TTreeNode; bClear: Boolean = True);
begin
end;

procedure TMyCouchDBClientForm.RichDisplay(node: TTreeNode; bClear: Boolean = True);
var
  jsDocument: TJSONObject;
  sCode, sContent, sParentCode, sParentDocType, sContext: string;
  range: TStyledRange;
  i, j, nDisplayIndex, nOldShift: Integer;
  ssRichText: TStrings;
  richSettings: TRichSettings;
  ms: TMemoryStream;
  hClipboard: HGLOBAL;
  hRichTextHandle, hPictureHandle: HGLOBAL;
  pcSource, pcDest: PChar;
  size: Integer;
  nodeData: TBookTreeNodeData;
begin
  if bClear then begin
    richDocument.Lines.Clear;
    m_nShift := 0;
  end;
  if node = nil then
    Exit;
  if node.Data = nil then
    Exit;
  jsDocument := TBookTreeNodeData(node.Data).m_jsObject;
  nDisplayIndex := -1;
  sCode := jsDocument.Values['code'].Value;
  // Если формируется вложение и попадается картинка, все, что накопилось в RichEdit,
  // через Clipboard записывается в массив фрагментов документа
  if (sCode = 'I_Illus') and m_bBuildDocAttachment then begin
    if m_nShift > 0 then begin
      richDocument.SelStart := 0;
      richDocument.SelLength := MaxInt;
      richDocument.CopyToClipboard;
      if not Clipboard.HasFormat(m_nClipboardRTF) then begin
        MessageDlg('Буфер обмена не содержит данных в формате RTF', mtError, [mbOK], 0);
        Exit;
      end;
      hClipboard := Clipboard.GetAsHandle(m_nClipboardRTF);
      size := GlobalSize(hClipboard);
      hRichTextHandle := GlobalAlloc(GMEM_MOVEABLE, size + 1);
      pcSource := PChar(GlobalLock(hClipboard));
      pcDest := PChar(GlobalLock(hRichTextHandle));
      CopyMemory(pcDest, pcSource, size);
      pcDest[size] := #0;
      GlobalUnlock(hClipboard);
      GlobalUnlock(hRichTextHandle);
      m_RichImages.Add(TRichImage.Create(ritText, hRichTextHandle));
      richDocument.Lines.Clear;
      m_nShift := 0;
    end;
    // Затем в массив фрагментов записывается встретившаяся картинка
    ms := TMemoryStream.Create;
    if LoadPicture(jsDocument, ms) <> '' then begin
      hPictureHandle := GlobalAlloc(GMEM_MOVEABLE, ms.Size);
      pcDest := PChar(GlobalLock(hPictureHandle));
      CopyMemory(pcDest, ms.Memory, ms.Size);
      GlobalUnlock(hPictureHandle);
      m_RichImages.Add(TRichImage.Create(ritPicture, hPictureHandle));
    end;
    ms.Free;
    // Под рисунком будет отображаться только значение с индексом 1.
    // Заменяющий картинку текст не выводится в документ. При обычном отображении
    // документа в RichEdit выводятся все значения (nDisplayIndex = -1). Это костыль.
    nDisplayIndex := 1;
  end;
  if (node.Parent <> nil) and (node.Parent.Data <> nil) then begin
    sParentCode := TBookTreeNodeData(node.Parent.Data).m_jsObject.Values['code'].Value;
    sParentDocType := GetDocType(sParentCode);
    if sParentDocType = 'tableRow' then
      Exit;
  end;
  sContext := GetDocContext(node);
  if GetDisplayIndexByContext(jsDocument, sContext) < 0 then
    sContext := '';
  ssRichText := TStringList.Create;
  try
    if not GetRichText(jsDocument, node, nDisplayIndex, sContext, ssRichText) then
      Exit;
    nOldShift := m_nShift;
    for i := 0 to ssRichText.Count - 1 do begin
      richSettings := TRichSettings(ssRichText.Objects[i]);
      sContent := ssRichText[i];
      richDocument.Lines.Add(sContent);
      richDocument.SelStart := m_nShift;
      richDocument.SelLength := Length(sContent);
      ApplyTextSettings(richSettings.textSettings, richDocument.Paragraph, richDocument.SelAttributes);
      for j := 0 to richSettings.styleRanges.Count - 1 do begin
        range := TStyledRange(richSettings.styleRanges[j]);
        richDocument.SelStart := range.startPos - 1 + m_nShift;
        richDocument.SelLength := range.endPos - range.startPos + 1;
        richDocument.SelAttributes.Assign(range.font);
      end;
      m_nShift := m_nShift + Length(sContent) + 2;
      richDocument.SelStart := 0;
    end;
    nodeData := TBookTreeNodeData(node.Data);
    nodeData.m_nStartPos := nOldShift;
    nodeData.m_nEndPos := m_nShift - 1;
    nodeData.m_bHighlighted := False;
    if m_nShift - 1 > nOldShift then
      m_BookNodeInfoList.Add(node);
  finally
    for i := 0 to ssRichText.Count - 1 do begin
      ssRichText.Objects[i].Free;
      ssRichText.Objects[i] := nil;
    end;
    ssRichText.Free;
  end;
end;

function TMyCouchDBClientForm.ShowAttachment(jsDocument: TJSONObject): Boolean;
var
  jsAttachments, jsDocAttachment: TJSONObject;
  sID, sMyDataFolder, sZipFileName, sFileName, sFileExt: string;
  fs: TFileStream;
  i: Integer;
  wordApp: _Application;
  newTemplate, saveWithDocument, _unit: OleVariant;
begin
  Result := False;
  if jsDocument = nil then
    Exit;
  jsAttachments := jsDocument.Values['_attachments'] as TJSONObject;
  if jsAttachments = nil then
    Exit;
  jsDocAttachment := jsAttachments.Values['doc.zip'] as TJSONObject;
  if jsDocAttachment = nil then
    Exit;

  // Скачивание вложения
  sID := jsDocument.Values['_id'].Value;
  sMyDataFolder := GetAppDataFolder + 'MyCouchDBClient\';
  sZipFileName := sMyDataFolder + 'doc.zip';
  fs := TFileStream.Create(sZipFileName, fmCreate);
  if not m_couchDB.DownloadAttachment(sID, 'doc.zip', fs) then begin
    MessageDlg(m_couchDB.m_sResultString, mtError, [mbOK], 0);
    fs.Free;
    Exit;
  end;
  fs.Free;

  // Извлечение RTF из архива
  if not DirectoryExists(sMyDataFolder + 'doc') then
    CreateDir(sMyDataFolder + 'doc');
  AbUnZipper1.FileName := sZipFileName;
  AbUnZipper1.BaseDirectory := sMyDataFolder + 'doc';
  AbUnZipper1.ExtractFiles('*.*');

  wordApp := CoWordApplication.Create;
  wordApp.Visible := True;
  newTemplate := True;
  wordApp.Documents.Add(EmptyParam, newTemplate, EmptyParam, EmptyParam);
  wordApp.Selection.PageSetup.LeftMargin := wordApp.CentimetersToPoints(1);
  wordApp.Selection.PageSetup.RightMargin := wordApp.CentimetersToPoints(1);
  saveWithDocument := True;
  _unit := wdStory;

  for i := 0 to AbUnZipper1.Count - 1 do begin
    sFileName := sMyDataFolder + 'doc\' + AbUnZipper1.Items[i].FileName;
    sFileExt := ExtractFileExt(sFileName);
    if sFileExt = '.rtf' then
      wordApp.Selection.InsertFile(sFileName, EmptyParam, EmptyParam, EmptyParam, EmptyParam)
    else if sFileExt = '.jpg' then begin
      wordApp.Selection.ParagraphFormat.Alignment := wdAlignParagraphCenter;
      wordApp.Selection.InlineShapes.AddPicture(sFileName, EmptyParam, saveWithDocument, EmptyParam);
      wordApp.Selection.Collapse(EmptyParam);
      wordApp.Selection.EndKey(_unit, EmptyParam);
      wordApp.Selection.TypeParagraph;
    end;
    DeleteFile(sFileName);
  end;

  AbUnZipper1.CloseArchive;
  DeleteFile(sZipFileName);
  RemoveDir(sMyDataFolder + 'doc');

  Result := True;
end;

procedure TMyCouchDBClientForm.DisplayNestedDocuments(node: TTreeNode);
var
  i: Integer;
  nodeData: TBookTreeNodeData;
begin
  RichDisplay(node, False);
  nodeData := TBookTreeNodeData(node.Data);
  for i := 0 to node.Count - 1 do
    DisplayNestedDocuments(node.Item[i]);
end;
}

function TMyCouchDBClientForm.ReadDocStyles(sFileName: string; var sError: string): Boolean;
var
  fs: TFileStream;
  size: Integer;
  buffer: TArray<Byte>;
begin
  Result := False;
  if (sFileName = '') or not FileExists(sFileName)  then begin
    sError := Format('Файл "%s" не существует', [sFileName]);
    Exit;
  end;
  m_jsDocStyles.Free;
  fs := TFileStream.Create(sFileName, fmOpenRead or fmShareDenyWrite);
  size := fs.Seek(0, soFromEnd);
  SetLength(buffer, size);
  fs.Seek(0, soFromBeginning);
  fs.Read(buffer[0], size);
  fs.Free;
  try
    m_jsDocStyles := TJSONObject.ParseJSONValue(buffer, 0) as TJSONObject;
    if m_jsDocStyles = nil then begin
      sError := Format('Файл "%s" не является корректным JSON-файлом', [sFileName]);
      Exit;
    end;
    Result := True;
  finally
    SetLength(buffer, 0);
  end;
end;

function TMyCouchDBClientForm.GetDisplayCount(jsDocument: TJSONObject): Integer;
var
  jsDocs: TJSONObject;
  jlDisplay: TJSONArray;
  sCode: string;
begin
  Result := 0;
  if (jsDocument = nil) or (jsDocument.Values['code'] = nil) or (m_jsDocStyles = nil) then
    Exit;
  jsDocs := m_jsDocStyles.Values['docs'] as TJSONObject;
  if jsDocs = nil then
    Exit;
  sCode := jsDocument.Values['code'].Value;
  if jsDocs.Values[sCode] = nil then
    Exit;
  jlDisplay := (jsDocs.Values[sCode] as TJSONObject).Values['display'] as TJSONArray;
  if jlDisplay = nil then
    Exit;
  Result := jlDisplay.Count;
end;

function TMyCouchDBClientForm.GetAttrValue(jsDocument: TJSONObject; sAttribute: string;
    sDateTimeFormat: string = '';  bSubstituteEnums: Boolean = True): string;
var
  ssNestedAttrList: TStringList;
  nLevels, i, j, bracketPos1, bracketPos2, index, code, iDate, iValue: Integer;
  jsAttr: TJSONObject;
  jlAttr, jlAttrList: TJSONArray;
  jsAttrBase: TJSONValue;
  sCurAttr, sIndex: string;
  attrItem: TAttributeItem;
begin
  Result := '';
  if (jsDocument = nil) or (sAttribute = '') then
    Exit;
  ssNestedAttrList := TStringList.Create;
  nLevels := ExtractStrings(['.'], [], PWideChar(sAttribute), ssNestedAttrList);
  if nLevels = 0 then
    Exit;
  try
    jsAttr := jsDocument.Values['attributes'] as TJSONObject;
    if jsAttr = nil then begin
      jsAttr := jsDocument.Values['properties'] as TJSONObject;
      if jsAttr = nil then
        Exit;
    end;
    for i := 0 to nLevels - 1 do begin
      sCurAttr := Trim(ssNestedAttrList[i]);
      index := -1;
      bracketPos1 := Pos('[', sCurAttr);
      if bracketPos1 > 0 then begin
        bracketPos2 := Pos(']', sCurAttr);
        if bracketPos2 < bracketPos1 then
          Exit;
        sIndex := Trim(MidStr(sCurAttr, bracketPos1 + 1, bracketPos2 - bracketPos1 - 1));
        if sIndex = '' then
          Exit;
        Val(sIndex, index, code);
        if code <> 0 then
          Exit;
        sCurAttr := LeftStr(sCurAttr, bracketPos1 -1 );
      end;
      if index >= 0 then begin
        if (jsAttr.Values[sCurAttr] = nil) or not (jsAttr.Values[sCurAttr] is TJSONArray) then
          Exit;
        jlAttr := jsAttr.Values[sCurAttr] as TJSONArray;
        if index >= jlAttr.Count then
          Exit;
        jsAttrBase := jlAttr.Items[index];
      end
      else
        jsAttrBase := jsAttr.Values[sCurAttr];
      if jsAttrBase = nil then
        Exit;
      if i < nLevels - 1 then begin
        if not (jsAttrBase is TJSONObject) then
          Exit;
        jsAttr := jsAttrBase as TJSONObject;
      end
      else begin
        if (jsAttrBase is TJSONTrue) or (jsAttrBase is TJSONFalse) then begin
          Result := jsAttrBase.Value;
        end
        else if (jsAttrBase is TJSONString) or (jsAttrBase is TJSONNumber) then begin
          if sDateTimeFormat <> '' then begin
            if jsAttrBase is TJSONString then
              Val(jsAttrBase.Value, iDate, code)
            else
              iDate := (jsAttrBase as TJSONNumber).AsInt;
            DateTimeToString(Result, sDateTimeFormat,
                EncodeDate(iDate div 10000, (iDate mod 10000) div 100, iDate mod 100));
          end
          else begin
            if (jsAttrBase is TJSONNumber) and bSubstituteEnums then begin
              attrItem := m_catalogue.items.GetItemByName(sCurAttr) as TAttributeItem;
              if attrItem.sValueType = 'enumeration' then begin
                iValue := (jsAttrBase as TJSONNumber).AsInt;
                for j := 0 to Length(attrItem.lListedValues) - 1 do
                  if attrItem.lListedValues[j].iCode = iValue then begin
                    Result := attrItem.lListedValues[j].sLabel;
                    Exit;
                  end;
              end;
            end;
            Result := jsAttrBase.Value;
          end;
        end
        else if jsAttrBase is TJSONArray then begin
          jlAttrList := jsAttrBase as TJSONArray;
          for j := 0 to jlAttrList.Count - 1 do
            if (jlAttrList.Items[j] is TJSONString) or (jlAttrList.Items[j] is TJSONNumber) then begin
              if j > 0 then
                Result := Result + ', ';
              Result := Result + jlAttrList.Items[j].Value;
            end;
        end;
        Exit;
      end;
    end;
  finally
    ssNestedAttrList.Free;
  end;
end;

function TMyCouchDBClientForm.GetDisplayValue(jsDocument: TJSONObject; index: Integer): string;
var
  jsProperties, jsDocs, jsDisplay: TJSONObject;
  jlDisplay: TJSONArray;
  sCode, sAttribute, sDateTimeFormat: string;
  sID: string;
begin
  Result := '';
  if (jsDocument = nil) or (index < 0) or (m_jsDocStyles = nil) then
    Exit;
  jsDocs := m_jsDocStyles.Values['docs'] as TJSONObject;
  if jsDocs = nil then
    Exit;
  if jsDocument.Values['code'] = nil then begin
    jsProperties := jsDocument.Values['properties'] as TJSONObject;
    if jsProperties = nil then
      Exit;
    if jsProperties.Values['code'] = nil then
      Exit;
    sCode := jsProperties.Values['code'].Value;
  end
  else
    sCode := jsDocument.Values['code'].Value;
  if jsDocs.Values[sCode] = nil then
    Exit;
  jlDisplay := (jsDocs.Values[sCode] as TJSONObject).Values['display'] as TJSONArray;
  if (jlDisplay = nil) or (index >= jlDisplay.Count) then
    Exit;
  jsDisplay := jlDisplay.Items[index] as TJSONObject;
  if jsDisplay.Values['attribute'] = nil then
    Exit;
  if (jsDisplay.Values['where'] <> nil) and (jsDisplay.Values['where'].Value = 'tree') then
    Exit;
  sAttribute := jsDisplay.Values['attribute'].Value;
  sDateTimeFormat := '';
  if jsDisplay.Values['dateTimeFormat'] <> nil then
    sDateTimeFormat := jsDisplay.Values['dateTimeFormat'].Value;
  Result := GetDisplayValue(jsDocument, sAttribute, sDateTimeFormat);
end;

function TMyCouchDBClientForm.GetDisplayValue(jsDocument: TJSONObject;
    sAttribute: string; sDateTimeFormat: string): string;
var
  sDocCode, sAttrExpr, sFormat, sParams, sAttrCode: string;
  pos1, pos2, nParams, i: Integer;
  ssParamsList: TStringList;
  varRecArray: TConstArray;
  jsProperties: TJSONObject;
begin
  Result := '';
  if (jsDocument = nil) or (sAttribute = '') then
    Exit;
  sAttrExpr := Trim(sAttribute);
  if sAttrExpr = '' then
    Exit;
  if sAttrExpr[1] = '(' then begin
    if sAttrExpr[Length(sAttrExpr)] <> ')' then
      Exit;
    pos1 := Pos('''', sAttrExpr);
    if pos1 = 0 then
      Exit;
    pos2 := LastDelimiter('''', sAttrExpr);
    if pos2 = pos1 then
      Exit;
    sFormat := Trim(MidStr(sAttrExpr, pos1 + 1, pos2 - pos1 - 1));
    if sFormat = '' then
      Exit;
    pos1 := PosEx(',', sAttrExpr, pos2 + 1);
    if pos1 = 0 then begin
      Result := sFormat;
      Exit;
    end;
    pos1 := PosEx('[', sAttrExpr, pos2 + 1);
    if pos1 = 0 then
      Exit;
    pos2 := LastDelimiter(']', sAttrExpr);
    if pos2 < pos1 then
      Exit;
    sParams := MidStr(sAttrExpr, pos1 + 1, pos2 - pos1 - 1);
    ssParamsList := TStringList.Create;
    try
      nParams := ExtractStrings([',', ' '], [], PWideChar(sParams), ssParamsList);
      if nParams = 0 then begin
        Result := sFormat;
        Exit;
      end;
      SetLength(varRecArray, nParams);
      for i := 0 to ssParamsList.Count - 1 do begin
        sAttrCode := ssParamsList[i];
        varRecArray[i].VType := vtAnsiString;
        varRecArray[i].VAnsiString := nil;
        if sAttrCode = '#name' then begin
          if jsDocument.Values['code'] = nil then begin
            jsProperties := jsDocument.Values['properties'] as TJSONObject;
            if jsProperties = nil then
              Exit;
            sDocCode := jsProperties.Values['code'].Value;
          end
          else
            sDocCode := jsDocument.Values['code'].Value;
          AnsiString(varRecArray[i].VAnsiString) := m_catalogue.GetNameByCode(sDocCode);
        end
        else
          AnsiString(varRecArray[i].VAnsiString) := GetAttrValue(jsDocument, sAttrCode);
      end;
      Result := Format(sFormat, varRecArray);
    finally
      ssParamsList.Free;
      FinalizeVarRecArray(varRecArray);
      SetLength(varRecArray, 0);
    end;
  end
  else begin
    if sAttrExpr = '#name' then begin
      sDocCode := jsDocument.Values['code'].Value;
      Result := m_catalogue.GetNameByCode(sDocCode);
    end
    else
      Result := GetAttrValue(jsDocument, sAttrExpr, sDateTimeFormat);
  end;
end;

function TMyCouchDBClientForm.GetTextExtent(sText: string; textSettings: TMyTextSettings;
    styleRanges: TObjectList; canvas: TControlCanvas): TSize;
var
  textExtent: TSize;
  styleRange: TStyledRange;
  beginPos, i, rightBoundary: Integer;
begin
  Result.cx := 0;
  Result.cy := 0;
  if (sText = '') or (canvas = nil) or (canvas.Handle = 0) then
    Exit;
  if (styleRanges = nil) or (styleRanges.Count = 0) then begin
    canvas.Font.Assign(textSettings.font);
    Result := canvas.TextExtent(sText);
    Exit;
  end;
  beginPos := 1;
  for i := 0 to styleRanges.Count - 1 do begin
    styleRange := TStyledRange(styleRanges[i]);
    if styleRange.startPos > beginPos then begin
      if styleRange.startPos > Length(sText) then
        System.Break;
      canvas.Font.Assign(textSettings.font);
      textExtent := canvas.TextExtent(MidStr(sText, beginPos, styleRange.startPos - beginPos));
      Result.cx := Result.cx + textExtent.cx;
      Result.cy := Max(Result.cy, textExtent.cy);
    end;
    canvas.Font.Assign(styleRange.font);
    rightBoundary := Min(styleRange.endPos, Length(sText));
    textExtent := canvas.TextExtent(MidStr(sText, styleRange.startPos,
        rightBoundary - styleRange.startPos + 1));
    Result.cx := Result.cx + textExtent.cx;
    Result.cy := Max(Result.cy, textExtent.cy);
    if rightBoundary = Length(sText) then
      Exit;
    beginPos := rightBoundary + 1;
  end;
  canvas.Font.Assign(textSettings.font);
  textExtent := canvas.TextExtent(MidStr(sText, beginPos, Length(sText) - beginPos + 1));
  Result.cx := Result.cx + textExtent.cx;
  Result.cy := Max(Result.cy, textExtent.cy);
end;

const TAB_INTERVAL = 36;

{
function TMyCouchDBClientForm.GetRichText2(jsDocument: TJSONObject; node: TTreeNode; nDisplayIndex: Integer;
    sContext: string; var ssRichText: TStrings; bAddEmbracingRange: Boolean = False): Boolean;
var
  jsDocs, jsDocDescr, jsDisplay: TJSONObject;
  jlDisplay: TJSONArray;
  sCode, sAttrCode, sDateTimeFormat, sLine: string;
  textSettings: TMyTextSettings;
  richSettings: TRichSettings;
  index: Integer;
begin
  Result := False;
  if (jsDocument = nil) or (jsDocument.Values['code'] = nil) or (ssRichText = nil) or (m_jsDocStyles = nil) then
    Exit;
  jsDocs := m_jsDocStyles.Values['docs'] as TJSONObject;
  if jsDocs = nil then
    Exit;
  sCode := jsDocument.Values['code'].Value;
  jsDocDescr := jsDocs.Values[sCode] as TJSONObject;
  if jsDocDescr = nil then
    Exit;
  jlDisplay := jsDocDescr.Values['display'] as TJSONArray;
  if jlDisplay = nil then
    Exit;
  textSettings := nil;
  try
    for index := 0 to jlDisplay.Count - 1 do begin
      if (nDisplayIndex >= 0) and (index <> nDisplayIndex) then
        Continue;
      jsDisplay := jlDisplay.Items[index] as TJSONObject;
      if not(((sContext = '') and (jsDisplay.Values['context'] = nil)) or
          ((sContext <> '') and (jsDisplay.Values['context'] <> nil) and
          DoesSubContextMatch(jsDisplay.Values['context'].Value, sContext))) then
        Continue;
      textSettings := TMyTextSettings.Create;
      if not GetTextSettings(jsDocument, index, sContext, textSettings) then
        Exit;
      if (jsDocDescr.Values['type'] <> nil) and (jsDocDescr.Values['type'].Value = 'tableRow') then begin
      end
      else begin
        if jsDisplay.Values['attribute'] = nil then
          Continue;
        sLine := '';
        sAttrCode := jsDisplay.Values['attribute'].Value;
        if (jsDisplay.Values['where'] = nil) or (jsDisplay.Values['where'].Value = 'everywhere') then begin
          sDateTimeFormat := '';
          if jsDisplay.Values['dateTimeFormat'] <> nil then
            sDateTimeFormat := jsDisplay.Values['dateTimeFormat'].Value;
          sLine := GetDisplayValue(jsDocument, sAttrCode, sDateTimeFormat);
        end;
        if sLine = '' then
          Continue;
        richSettings := TRichSettings.Create(textSettings, nil);
        ssRichText.AddObject(sLine, richSettings);
      end;
    end;
    Result := True;
  finally
    textSettings.Free;
  end;
end;

function TMyCouchDBClientForm.GetRichText(jsDocument: TJSONObject; node: TTreeNode; nDisplayIndex: Integer;
    sContext: string; var ssRichText: TStrings; bAddEmbracingRange: Boolean): Boolean;
var
  jsDocs, jsDisplay, jsDocDescr, jsChildDoc, jsParentDoc, jsPreviousDoc, jsAttributes: TJSONObject;
  jlDisplay, jlHeaders, jlHeaderRow, jlValues: TJSONArray;
  sCode, sAttrCode, sFieldValue, sFieldValueOld, sPart, sPartPlus, sLine, sTag, sColummns: string;
  i, j, index, childIndex, maxFieldSize, nFieldDisplayCount, wordPos, nTabs,
      curTabPos, iHeader, iPos1, iPos2, nColumns: Integer;
  ssFields, ssWordsList, ssFieldLinesList, ssColumns: TStringList;
  canvas: TControlCanvas;
  bSomethingLeft, bFirstRow, bFreeHeaders: Boolean;
  textSettings, lineTextSettings: TMyTextSettings;
  fieldStyleRanges, lineStyleRanges, tempStyleRanges: TObjectList;
  richSettings, fieldRichSettings: TRichSettings;
  styleRange, styleRangeToAdd: TStyledRange;
  fields: TObjectList;
  ssFieldValues: TStrings;
  shiftTabs: array of Integer;
  fieldExtent, fieldExtentPlus: TSize;
  bFirstLineA, bMoreWordsA: array of Boolean;
  parentNode: TTreeNode;
  sValue, sDateTimeFormat: string;
begin
  Result := False;
//  ssRichText := nil;
  ssFields := TStringList.Create;
  canvas := TControlCanvas.Create;
  fields := nil;
  if (jsDocument = nil) or (jsDocument.Values['code'] = nil) or (m_jsDocStyles = nil) then
    Exit;
  jsDocs := m_jsDocStyles.Values['docs'] as TJSONObject;
  if jsDocs = nil then
    Exit;
  sCode := jsDocument.Values['code'].Value;
  jsDocDescr := jsDocs.Values[sCode] as TJSONObject;
  if jsDocDescr = nil then
    Exit;
  jlDisplay := jsDocDescr.Values['display'] as TJSONArray;
  if jlDisplay = nil then
    Exit;
//  ssRichText := TStringList.Create;
  textSettings := TMyTextSettings.Create;
  jlHeaders := nil;
  bFreeHeaders := False;
  try
    for index := 0 to jlDisplay.Count - 1 do begin
      if (nDisplayIndex >= 0) and (index <> nDisplayIndex) then
        Continue;
      jsDisplay := jlDisplay.Items[index] as TJSONObject;
      if not(((sContext = '') and (jsDisplay.Values['context'] = nil)) or
          ((sContext <> '') and (jsDisplay.Values['context'] <> nil) and
          DoesSubContextMatch(jsDisplay.Values['context'].Value, sContext))) or
          not IsConditionMet(jsDocument, jsDisplay) then
        Continue;
      if not GetTextSettings(jsDocument, index, sContext, textSettings) then begin
        textSettings.Free;
        textSettings := TMyTextSettings.Create;
      end;
      if (jsDocDescr.Values['type'] <> nil) and (jsDocDescr.Values['type'].Value = 'tableRow') then begin
        if node = nil then
          Exit;
        if node.Index = 0 then
          bFirstRow := True
        else begin
          jsPreviousDoc := TBookTreeNodeData(node.Parent.Item[node.Index - 1].Data).m_jsObject;
          bFirstRow := not (jsPreviousDoc.Values['code'].Value = sCode);
        end;
        iHeader := -1;
//        if jsDocument.Values['my_seqNumber'].Value = 1 then begin
        if jsDisplay.Values['columnsAttr'] <> nil then begin
          jsParentDoc := TBookTreeNodeData(node.Parent.Data).m_jsObject;
          jsAttributes := jsParentDoc.Values['attributes'] as TJSONObject;
          if jsAttributes.Values[jsDisplay.Values['columnsAttr'].Value] <> nil then begin
            sColummns := jsAttributes.Values[jsDisplay.Values['columnsAttr'].Value].Value;
            ssColumns := TStringList.Create;
            ExtractStrings([';'], [], PAnsiChar(sColummns), ssColumns);
            if ssColumns.Count = 0 then begin
              ssColumns.Free;
              iPos1 := 1;
              nColumns := 0;
              while True do begin
                iPos1 := PosEx(';', sColummns, iPos1);
                if iPos1 > 0 then begin
                  nColumns := nColumns + 1;
                  iPos1 := iPos1 + 1;
                end
                else
                  System.Break;
              end;
              if nColumns = 0 then begin
                WriteLn(fLog, Format('Не удается определить число колонок по атрибуту %s="%s" объекта %s',
                    [jsDisplay.Values['columnsAttr'].Value, sColummns, jsParentDoc.Values['_id'].Value]));
                Flush(fLog);
              end;
              nColumns := nColumns + 1;
            end
            else begin
              if bFirstRow then begin
                jlHeaders := TJSONArray.Create;
                jlHeaderRow := TJSONArray.Create;
                if ssColumns.Count > 0 then begin
                  for i := 0 to ssColumns.Count - 1 do
                    jlHeaderRow.Add(ssColumns[i]);
                  iHeader := 0;
                  jlHeaders.Add(jlHeaderRow);
                  bFreeHeaders := True;
                end;
              end;
              nColumns := ssColumns.Count;
              ssColumns.Free;
            end;
            SetLength(textSettings.tabs, nColumns - 1);
            maxFieldSize := (Round(richDocument.ClientWidth / Screen.PixelsPerInch * 72) -
                textSettings.rightIndent - textSettings.firstIndent) div nColumns;
            for i := 0 to nColumns - 2 do
              textSettings.tabs[i] := textSettings.firstIndent + (i + 1) * maxFieldSize;
          end;
        end
        else if bFirstRow then begin
          jlHeaders := jsDisplay.Values['headers'] as TJSONArray;
          if (jlHeaders <> nil) and (jlHeaders.Count > 0) then
            iHeader := 0;
        end;
        while True do begin
          fields := TObjectList.Create;
          if iHeader >= 0 then begin
            jlHeaderRow := jlHeaders.Items[iHeader] as TJSONArray;
            for i := 0 to jlHeaderRow.Count - 1 do begin
              ssFieldValues := TStringList.Create;
              sValue := jlHeaderRow.Items[i].Value;
              richSettings := TRichSettings.Create(textSettings, TObjectList.Create);
              richSettings.textSettings.alignment := taCenter;
              ssFieldValues.AddObject(sValue, richSettings);
              fields.Add(ssFieldValues);
            end;
          end
          else begin
            jlValues := jsDisplay.Values['values'] as TJSONArray;
            if (jlValues <> nil) then
              for i := 0 to jlValues.Count - 1 do begin
                ssFieldValues := TStringList.Create;
                sValue := GetDisplayValue(jsDocument, jlValues.Items[i].Value, '');
                richSettings := TRichSettings.Create(textSettings, TObjectList.Create);
                richSettings.textSettings.alignment := taCenter;
                ssFieldValues.AddObject(sValue, richSettings);
                fields.Add(ssFieldValues);
              end
            else
              for i := 0 to node.Count - 1 do begin
                if node.Item[i].Data = nil then
                  Exit;
                jsChildDoc := TBookTreeNodeData(node.Item[i].Data).m_jsObject;
                if GetDocType(jsChildDoc) <> 'tableRow' then begin
                  ssFieldValues := TStringList.Create;
                  GetRichText(jsChildDoc, nil, -1, sContext + '/' + sCode, ssFieldValues, True);
                  fields.Add(ssFieldValues);
                end;
              end;
          end;
          nTabs := Length(textSettings.tabs);
          if fields.Count - 1 > nTabs then begin
            SetLength(textSettings.tabs, fields.Count - 1);
            if nTabs > 0 then
              curTabPos := textSettings.tabs[nTabs - 1]
            else
              curTabPos := 0;
            for i := nTabs to fields.Count - 2 do begin
              curTabPos := curTabPos + TAB_INTERVAL;
              textSettings.tabs[i] := curTabPos;
            end;
          end;
          SetLength(shiftTabs, fields.Count);
          SetLength(bFirstLineA, fields.Count);
          SetLength(bMoreWordsA, fields.Count);
          for i := 0 to fields.Count - 1 do begin
            bFirstLineA[i] := True;
            bMoreWordsA[i] := False;
          end;
          canvas.Control := richDocument;
          bSomethingLeft := True;
          while bSomethingLeft do begin
            sLine := '';
            lineStyleRanges := TObjectList.Create;
            bSomethingLeft := False;
            for i := 0 to fields.Count - 1 do begin
              shiftTabs[i] := 0;
              bMoreWordsA[i] := False;
              if i = 0 then
                maxFieldSize := textSettings.tabs[i] - textSettings.firstIndent - 3
              else if i = fields.Count - 1 then
                maxFieldSize := Round(richDocument.ClientWidth / Screen.PixelsPerInch * 72) -
                    textSettings.rightIndent - textSettings.tabs[i - 1] - 10
              else
                maxFieldSize := textSettings.tabs[i] - textSettings.tabs[i - 1] - 3;
              ssFieldValues := TStrings(fields[i]);
              if (ssFieldValues <> nil) and (ssFieldValues.Count > 0) then
                sFieldValue := ssFieldValues[0]
              else
                sFieldValue := '';
              fieldRichSettings := nil;
              sFieldValueOld := sFieldValue;
              sFieldValue := Trim(sFieldValue);
              if sFieldValue <> '' then begin
                fieldRichSettings := TRichSettings(ssFieldValues.Objects[0]);
                if bFirstLineA[i] then
                  maxFieldSize := maxFieldSize - fieldRichSettings.textSettings.firstIndent -
                      fieldRichSettings.textSettings.rightIndent
                else
                  maxFieldSize := maxFieldSize - fieldRichSettings.textSettings.firstIndent -
                      fieldRichSettings.textSettings.leftIndent - fieldRichSettings.textSettings.rightIndent;
//                ssFieldLinesList := TStringList.Create;
//                ExtractStrings([], [], PAnsiChar(sFieldValue), ssFieldLinesList);
                iPos2 := Pos(#10, sFieldValue);
                if iPos2 > 0 then
                  sFieldValue := Trim(LeftStr(sFieldValue, iPos2 - 1));
//                ssFieldLinesList.Free;
                fieldExtent := GetTextExtent(sFieldValue + ' ', fieldRichSettings.textSettings,
                    fieldRichSettings.styleRanges, canvas);
                if Round(fieldExtent.cx / Screen.PixelsPerInch * 72) > maxFieldSize then begin
                  ssWordsList := TStringList.Create;
                  ExtractStrings([' ', '-'], [], PAnsiChar(sFieldValue), ssWordsList);
                  if ssWordsList.Count > 0 then begin
                    sPart := ssWordsList[0];
                    fieldExtent := GetTextExtent(sPart + ' ', fieldRichSettings.textSettings,
                        fieldRichSettings.styleRanges, canvas);
                    if maxFieldSize > 10 then
                      while Round(fieldExtent.cx / Screen.PixelsPerInch * 72) > maxFieldSize do begin
                        sPart := LeftStr(sPart, Length(sPart) - 1);
                        fieldExtent := GetTextExtent(sPart + ' ', fieldRichSettings.textSettings,
                            fieldRichSettings.styleRanges, canvas);
                      end;
                    if Length(sPart) < Length(ssWordsList[0]) then
                      sFieldValue := sPart
                    else begin
                      wordPos := Length(ssWordsList[0]) + 1;
                      for j := 1 to ssWordsList.Count - 1 do begin
                        wordPos := PosEx(ssWordsList[j], sFieldValue, wordPos);
                        sPart := LeftStr(sFieldValue, wordPos - 1);
                        sPartPlus := LeftStr(sFieldValue, wordPos + Length(ssWordsList[j]) - 1);
                        fieldExtentPlus := GetTextExtent(sPartPlus + ' ', fieldRichSettings.textSettings,
                            fieldRichSettings.styleRanges, canvas);
                        if Round(fieldExtentPlus.cx / Screen.PixelsPerInch * 72) > maxFieldSize then begin
                          bMoreWordsA[i] := True;
                          System.Break;
                        end
                        else begin
                          fieldExtent := fieldExtentPlus;
                          wordPos := wordPos + Length(ssWordsList[j]);
                        end;
                      end;
                      sFieldValue := sPart;
                    end;
                    ssWordsList.Free;
                  end;
                end;
              end;
              if i > 0 then
                sLine := sLine + #9;
              if sFieldValue <> '' then begin
                // Добавим стилистические интервалы текущего поля в строку таблицы и
                // сдвинем границы оставшихся интервалов поля, поскольку оно укорачивается
                // на длину части поля, которая выводится в текущую строку.
                // Не перешедшие на следующую строку интервалы поля удалим.
                iPos1 := Pos(sFieldValue, sFieldValueOld);
                iPos2 := iPos1 + Length(sFieldValue) - 1;
                for j := fieldRichSettings.styleRanges.Count - 1 downto 0 do begin
                  styleRange := TStyledRange(fieldRichSettings.styleRanges[j]);
                  if styleRange.startPos <= iPos2 then begin
                    styleRangeToAdd := TStyledRange.Create(styleRange);
                    styleRangeToAdd.startPos := styleRangeToAdd.startPos - iPos1 + 1 + Length(sLine);
                    if styleRangeToAdd.endPos > iPos2 then
                      styleRangeToAdd.endPos := iPos2;
                    styleRangeToAdd.endPos := styleRangeToAdd.endPos - iPos1 + 1 + Length(sLine);
                    lineStyleRanges.Add(styleRangeToAdd);
                    if styleRange.endPos > iPos2 then begin
                      styleRange.startPos := 1;
                      styleRange.endPos := styleRange.endPos - iPos2;
                    end
                    else begin
                      fieldRichSettings.styleRanges.Extract(styleRange);
                      styleRange.Free;
                    end;
                  end
                  else begin
                    styleRange.startPos := styleRange.startPos - iPos2;
                    styleRange.endPos := styleRange.endPos - iPos2;
                  end;
                end;
                sLine := sLine + sFieldValue;
                ssFieldValues[0] := MidStr(sFieldValueOld, iPos2 + 1, Length(sFieldValueOld));
                if fieldRichSettings.textSettings.alignment = taCenter then
                  shiftTabs[i] := (maxFieldSize - Round(fieldExtent.cx / Screen.PixelsPerInch * 72)) div 2
                else if (fieldRichSettings.textSettings.firstIndent <> 0) or
                    (fieldRichSettings.textSettings.leftIndent <> 0) then begin
                  if bFirstLineA[i] then
                    shiftTabs[i] := fieldRichSettings.textSettings.firstIndent
                  else
                    shiftTabs[i] := fieldRichSettings.textSettings.firstIndent +
                        fieldRichSettings.textSettings.leftIndent;
                end;
                if Trim(ssFieldValues[0]) <> '' then
                  bSomethingLeft := True
                else begin
                  ssFieldValues.Objects[0].Free;
                  ssFieldValues.Delete(0);
                  if ssFieldValues.Count > 0 then
                    bSomethingLeft := True;
                end;
              end;
              bFirstLineA[i] := not bMoreWordsA[i];
            end;
            lineTextSettings := TMyTextSettings.Create;
            lineTextSettings.Assign(textSettings);
            if iHeader >= 0 then
              lineTextSettings.font.Style := lineTextSettings.font.Style + [fsBold];
            for i := 0 to fields.Count - 1 do
              if i = 0 then
                lineTextSettings.firstIndent := lineTextSettings.firstIndent + shiftTabs[i]
              else
                lineTextSettings.tabs[i - 1] := lineTextSettings.tabs[i - 1] + shiftTabs[i];
            richSettings := TRichSettings.Create(lineTextSettings, lineStyleRanges);
            ssRichText.AddObject(sLine, richSettings);
            lineTextSettings.Free;
          end;
          SetLength(shiftTabs, 0);
          SetLength(bFirstLineA, 0);
          SetLength(bMoreWordsA, 0);
          fields.Free;
          fields := nil;
          if iHeader < 0 then
            System.Break;
          if iHeader < jlHeaders.Count - 1 then
            iHeader := iHeader + 1
          else
            iHeader := -1;
        end;
///////////////////////////////////////////////
        for i := 0 to node.Count - 1 do begin
          if node.Item[i].Data = nil then
            Exit;
          jsChildDoc := TBookTreeNodeData(node.Item[i].Data).m_jsObject;
          if GetDocType(jsChildDoc) = 'tableRow' then begin
            GetRichText(jsChildDoc, node.Item[i], -1, sContext + '/' + sCode, ssRichText);
          end;
        end;
///////////////////////////////////////////////
      end
      else begin
        if jsDisplay.Values['attribute'] = nil then
          Continue;
        sLine := '';
        sAttrCode := jsDisplay.Values['attribute'].Value;
        if (jsDisplay.Values['where'] = nil) or (jsDisplay.Values['where'].Value = 'everywhere') then begin
          sDateTimeFormat := '';
          if jsDisplay.Values['dateTimeFormat'] <> nil then
            sDateTimeFormat := jsDisplay.Values['dateTimeFormat'].Value;
          sLine := GetDisplayValue(jsDocument, sAttrCode, sDateTimeFormat);
        end;
        if sLine = '' then
          Continue;
        case textSettings.letterCase of
          lcUpperCase: sLine := AnsiUpperCase(sLine);
          lcLowerCase: sLine := AnsiLowerCase(sLine);
          lcFirstUpper: sLine := AnsiUpperCase(LeftStr(sLine, 1)) +
              AnsiLowerCase(MidStr(sLine, 2, Length(sLine) - 1));
        end;
        lineStyleRanges := TObjectList.Create;
        if not StripStyleTags(sLine, textSettings.font, lineStyleRanges) then
          Continue;
        if bAddEmbracingRange then begin
          sTag := '';
          if fsBold in textSettings.font.Style then
            sTag := sTag + '\b';
          if fsItalic in textSettings.font.Style then
            sTag := sTag + '\i';
          if sTag <> '' then begin
            tempStyleRanges := lineStyleRanges;
            tempStyleRanges.Add(TStyledRange.Create(1, Length(sLine), sTag, textSettings.font));
            lineStyleRanges := TObjectList.Create;
            ReorderStyleRanges(textSettings.font, tempStyleRanges, lineStyleRanges);
          end;
        end;
        for i := 0 to lineStyleRanges.Count - 1 do begin
          styleRange := TStyledRange(lineStyleRanges[i]);
          if Pos('\c', styleRange.tag) > 0 then
            if (styleRange.startPos = 1) and (styleRange.endPos = Length(sLine)) then begin
              textSettings.alignment := taCenter;
              System.Break;
            end;
        end;
        richSettings := TRichSettings.Create(textSettings, lineStyleRanges);
        ssRichText.AddObject(sLine, richSettings);
      end;
    end;
    Result := True;
  finally
    if bFreeHeaders then
      jlHeaders.Free;
    if not Result then begin
      ssRichText.Free;
      ssRichText := nil;
    end;
    if canvas <> nil then
      canvas.FreeHandle;
    canvas.Free;
    ssFields.Free;
    textSettings.Free;
    fields.Free;
  end;
end;
}

function TMyCouchDBClientForm.GetTextSettings(jsDocument: TJSONObject;
    displayIndex: Integer; sContext: string; textSettings: TMyTextSettings): Boolean;
var
  jsStyles, jsDocs, jsDisplay, jsStyle, jsParaAttributes, jsTextAttributes: TJSONObject;
  jlDisplay, jlTabs, jlFontStyle: TJSONArray;
  sCode, sStyle, sAlignment, sNumbering, sFontStyle, sFontPich, sLetterCase: string;
  ssStyles: TStringList;
  i, j, nTabs: Integer;
begin
  Result := False;
  if (jsDocument = nil) or (jsDocument.Values['code'] = nil) or (displayIndex < 0) or
      (textSettings = nil) or (m_jsDocStyles = nil) then
    Exit;
  jsStyles := m_jsDocStyles.Values['styles'] as TJSONObject;
  jsDocs := m_jsDocStyles.Values['docs'] as TJSONObject;
  if (jsStyles = nil) or (jsDocs = nil) then
    Exit;
  sCode := jsDocument.Values['code'].Value;
  if jsDocs.Values[sCode] = nil then
    Exit;
  jlDisplay := (jsDocs.Values[sCode] as TJSONObject).Values['display'] as TJSONArray;
  if jlDisplay = nil then
    Exit;
  if displayIndex >= jlDisplay.Count then
    Exit;
  jsDisplay := jlDisplay.Items[displayIndex] as TJSONObject;
  if not(((sContext = '') and (jsDisplay.Values['context'] = nil)) or
      ((sContext <> '') and (jsDisplay.Values['context'] <> nil) and
      DoesSubContextMatch(jsDisplay.Values['context'].Value, sContext))) or
      not IsConditionMet(jsDocument, jsDisplay) then
    Exit;
  if jsDisplay.Values['style'] = nil then
    Exit;
  sStyle := jsDisplay.Values['style'].Value;
  if sStyle = '' then
    Exit;
  ssStyles := TStringList.Create;
  try
    while sStyle <> '' do begin
      jsStyle := jsStyles.Values[sStyle] as TJSONObject;
      if jsStyle = nil then
        System.Break;
      ssStyles.Add(sStyle);
      if jsStyle.Values['base'] = nil then
        System.Break;
      sStyle := jsStyle.Values['base'].Value;
    end;
    if ssStyles.Count = 0 then
      Exit;
    for i := ssStyles.Count - 1 downto 0 do begin
      jsStyle := jsStyles.Values[ssStyles[i]] as TJSONObject;
      jsParaAttributes := jsStyle.Values['paraAttributes'] as TJSONObject;
      if jsParaAttributes <> nil then begin
        if jsParaAttributes.Values['alignment'] <> nil then begin
          sAlignment := jsParaAttributes.Values['alignment'].Value;
          if sAlignment = 'leftJustify' then
            textSettings.alignment := taLeftJustify
          else if sAlignment = 'center' then
            textSettings.alignment := taCenter
          else if sAlignment = 'rightJustify' then
            textSettings.alignment := taRightJustify;
        end;
        if jsParaAttributes.Values['firstIndent'] <> nil then
          textSettings.firstIndent := (jsParaAttributes.Values['firstIndent'] as TJSONNumber).AsInt;
        if jsParaAttributes.Values['leftIndent'] <> nil then
          textSettings.leftIndent := (jsParaAttributes.Values['leftIndent'] as TJSONNumber).AsInt;
        if jsParaAttributes.Values['rightIndent'] <> nil then
          textSettings.rightIndent := (jsParaAttributes.Values['rightIndent'] as TJSONNumber).AsInt;
        if jsParaAttributes.Values['numbering'] <> nil then begin
          sNumbering := jsParaAttributes.Values['numbering'].Value;
          if sNumbering = 'none' then
            textSettings.numbering := nsNone
          else if sNumbering = 'bullet' then
            textSettings.numbering := nsBullet;
        end;
        if jsParaAttributes.Values['tabCount'] <> nil then begin
          SetLength(textSettings.tabs, (jsParaAttributes.Values['tabCount'] as TJSONNumber).AsInt);
          jlTabs := jsParaAttributes.Values['tab'] as TJSONArray;
          if (jlTabs <> nil) and (jlTabs.Count > 0) then
            for j := 0 to jlTabs.Count - 1 do
              textSettings.tabs[j] := (jlTabs.Items[j] as TJSONNumber).AsInt;
        end;
      end;
      jsTextAttributes := jsStyle.Values['textAttributes'] as TJSONObject;
      if jsTextAttributes <> nil then begin
        if jsTextAttributes.Values['fontCharSet'] <> nil then
          textSettings.font.Charset := (jsTextAttributes.Values['fontCharSet'] as TJSONNumber).AsInt;
        if jsTextAttributes.Values['fontCharSet'] <> nil then
          textSettings.font.Name := jsTextAttributes.Values['fontName'].Value;
        if jsTextAttributes.Values['fontStyle'] <> nil then begin
          textSettings.font.Style := [];
          jlFontStyle := jsTextAttributes.Values['fontStyle'] as TJSONArray;
          for j := 0 to jlFontStyle.Count - 1 do begin
            sFontStyle := jlFontStyle.Items[j].Value;
            if sFontStyle = 'bold' then
              textSettings.font.Style := textSettings.font.Style + [fsBold]
            else if sFontStyle = 'italic' then
              textSettings.font.Style := textSettings.font.Style + [fsItalic]
            else if sFontStyle = 'underline' then
              textSettings.font.Style := textSettings.font.Style + [fsUnderline]
            else if sFontStyle = 'strikeOut' then
              textSettings.font.Style := textSettings.font.Style + [fsStrikeOut];
          end;
        end;
        if jsTextAttributes.Values['color'] <> nil then
          textSettings.font.Color := StrToInt(jsTextAttributes.Values['color'].Value);
        if jsTextAttributes.Values['size'] <> nil then
          textSettings.font.Size := StrToInt(jsTextAttributes.Values['size'].Value);
        if jsTextAttributes.Values['fontPitch'] <> nil then begin
          sFontPich := jsTextAttributes.Values['fontPitch'].Value;
          if sFontPich = 'default' then
            textSettings.font.Pitch := fpDefault
          else if sFontPich = 'fixed' then
            textSettings.font.Pitch := fpFixed
          else if sFontPich = 'variable' then
            textSettings.font.Pitch := fpVariable;
        end;
        if jsTextAttributes.Values['letterCase'] <> nil then begin
          sLetterCase := jsTextAttributes.Values['letterCase'].Value;
          if sLetterCase = 'upperCase' then
            textSettings.letterCase := lcUpperCase
          else if sLetterCase = 'lowerCase' then
            textSettings.letterCase := lcLowerCase
          else if sLetterCase = 'FirstUpper' then
            textSettings.letterCase := lcFirstUpper
          else
            textSettings.letterCase := lcNone;
        end;
      end;
    end;
    Result := True;
  finally
    ssStyles.Free;
  end;
end;

function TMyCouchDBClientForm.ApplyTextSettings(textSettings: TMyTextSettings; paraAttr: TParaAttributes;
    textAttr: TTextAttributes): Boolean;
var
  i: Integer;
begin
  Result := False;
  if (textSettings = nil) or (paraAttr = nil) or (textAttr = nil) then
    Exit;
  paraAttr.Alignment := textSettings.alignment;
  paraAttr.Numbering := textSettings.numbering;
  paraAttr.FirstIndent := textSettings.firstIndent;
  paraAttr.LeftIndent := textSettings.leftIndent;
  paraAttr.RightIndent := textSettings.rightIndent;
  paraAttr.TabCount := Length(textSettings.tabs);
  for i := 0 to paraAttr.TabCount - 1 do
    paraAttr.Tab[i] := textSettings.tabs[i];
  textAttr.Assign(textSettings.font);
  Result := True;
end;

function TMyCouchDBClientForm.GetDisplayIndexByContext(jsDocument: TJSONObject; sContext: string): Integer;
var
  jsDocs, jsDisplay: TJSONObject;
  jlDisplay: TJSONArray;
  sCode: string;
  i: Integer;
begin
  Result := -1;
  if (jsDocument = nil) or (jsDocument.Values['code'] = nil) or (m_jsDocStyles = nil) then
    Exit;
  jsDocs := m_jsDocStyles.Values['docs'] as TJSONObject;
  if jsDocs = nil then
    Exit;
  sCode := jsDocument.Values['code'].Value;
  if jsDocs.Values[sCode] = nil then
    Exit;
  jlDisplay := (jsDocs.Values[sCode] as TJSONObject).Values['display'] as TJSONArray;
  if jlDisplay = nil then
    Exit;
  for i := 0 to jlDisplay.Count - 1 do begin
    jsDisplay := jlDisplay.Items[i] as TJSONObject;
    if ((sContext = '') and (jsDisplay.Values['context'] = nil)) or ((sContext <> '') and
        (jsDisplay.Values['context'] <> nil) and
        DoesSubContextMatch(jsDisplay.Values['context'].Value, sContext)) and
        IsConditionMet(jsDocument, jsDisplay) then begin
      Result := i;
      Exit;
    end;
  end;
end;

function TMyCouchDBClientForm.GetDocType(jsDocument: TJSONObject): string;
var
  jsDocs, jsDoc: TJSONObject;
  sCode: string;
begin
  Result := '';
  if (jsDocument = nil) or (jsDocument.Values['code'] = nil) or (m_jsDocStyles = nil) then
    Exit;
  jsDocs := m_jsDocStyles.Values['docs'] as TJSONObject;
  if jsDocs = nil then
    Exit;
  sCode := jsDocument.Values['code'].Value;
  jsDoc := jsDocs.Values[sCode] as TJSONObject;
  if jsDoc = nil then
    Exit;
  if (jsDoc.Values['type'] <> nil) then
    Result := jsDoc.Values['type'].Value;
end;

function TMyCouchDBClientForm.GetDocType(sCode: string): string;
var
  jsDocs, jsDoc: TJSONObject;
begin
  Result := '';
  if m_jsDocStyles = nil then
    Exit;
  jsDocs := m_jsDocStyles.Values['docs'] as TJSONObject;
  if jsDocs = nil then
    Exit;
  jsDoc := jsDocs.Values[sCode] as TJSONObject;
  if jsDoc = nil then
    Exit;
  if (jsDoc.Values['type'] <> nil) then
    Result := jsDoc.Values['type'].Value;
end;

function TMyCouchDBClientForm.GetDocContext(node: TTreeNode): string;
var
  sContext: string;
  jsDoc: TJSONObject;
  curNode: TTreeNode;
begin
  Result := '';
  if node = nil then
    Exit;
  sContext := '';
  curNode := node.Parent;
  while curNode <> nil do begin
    if curNode.Data = nil then
      Exit;
    jsDoc := TBookTreeNodeData(curNode.Data).m_jsObject;
    if jsDoc.Values['code'] = nil then
      Exit;
    sContext := '/' + jsDoc.Values['code'].Value + sContext;
    curNode := curNode.Parent;
  end;
  Result := sContext;
end;

procedure TMyCouchDBClientForm.FormClose(Sender: TObject;
  var Action: TCloseAction);
var
  sMyDataFolder: string;
  iniFile: TIniFile;
begin
  sMyDataFolder := GetAppDataFolder + 'MyCouchDBClient\';
  iniFile := TIniFile.Create(sMyDataFolder + 'CouchDBClient.ini');
  if m_couchDB <> nil then begin
    iniFile.WriteString('Params', 'CouchDBServer', m_couchDB.m_sServer);
    iniFile.WriteString('Params', 'BooksDBName', m_couchDB.m_sBooksDBName);
    iniFile.WriteString('Params', 'GeoDBName', m_couchDB.m_sGeoDBName);
    iniFile.WriteBool('Params', 'SatelliteOn', chbxSatelliteOn.Checked);
    iniFile.WriteString('Params', 'CacheDir', m_sCacheDir);
    iniFile.WriteString('Params', 'SasChart', m_sSasChart);
    iniFile.WriteString('Params', 'Classifier', m_sClassifier);
  end;
  iniFile.Free;
//  m_RichImages.Free;
  if DmxActiveX1 <> nil then begin
    if DmxActiveX1.Maps_Count > 0 then
      DmxActiveX1.Delete_Map(m_sMapFile);
    DmxActiveX1.Save_Project(sMyDataFolder + 'geo.prj');
  end;
  CloseFile(fLog);
end;

procedure TMyCouchDBClientForm.LoadJSONActionExecute(Sender: TObject);
begin
  LoadBookOrMapForm := TLoadBookOrMapForm.Create(Application);
  LoadBookOrMapForm.m_couchDB := m_couchDB;
  LoadBookOrMapForm.m_catalogue := m_catalogue;
  LoadBookOrMapForm.m_jsDocStyles := m_jsDocStyles;
  LoadBookOrMapForm.ShowModal;
  if LoadBookOrMapForm.m_bAtLeastOneBookLoaded then
    BooksActionExecute(Self);
  LoadBookOrMapForm.Release;
  LoadBookOrMapForm := nil;
end;

procedure TMyCouchDBClientForm.BooksActionExecute(Sender: TObject);
var
  jsResponse, jsRow, jsChildrenCountResponse, jsDocument: TJSONObject;
  jlRows, jlChildrenCountRows: TJSONArray;
  nRows: Integer;
  treeNode: TTreeNode;
  i: Integer;
  sID, sCode, sDisplayName: string;
begin
  ClearCurrentBook;
  if not m_couchDB.GetBooks then begin
    MessageDlg(m_couchDB.m_sResultString, mtError, [mbOK], 0);
    Exit;
  end;
  jsResponse := TJSONObject.ParseJSONValue(m_couchDB.m_ssResponse.Text) as TJSONObject;
  try
    //m_couchDB.DecodeResponse;
    for i := 0 to tvBooks.Items.Count - 1 do begin
      TBookTreeNodeData(tvBooks.Items[i].Data).Free;
      tvBooks.Items[i].Data := nil;
    end;
    tvBooks.Items.Clear;
    memoContent.Lines.Clear;
//    nRows := jsResponse.Values['total_rows'].Value;
    jlRows := jsResponse.Values['rows'] as TJSONArray;
    nRows := jlRows.Count;
    if nRows > 0 then begin
//      jlRows := jsResponse.Values['rows'] as TJSONArray;
      treeNode := nil;
      for i := 0 to nRows - 1 do begin
        jsRow := jlRows.Items[i] as TJSONObject;
        sID := jsRow.Values['id'].Value;
        jsDocument := CreateCopyJS(jsRow.Values['doc'], '') as TJSONObject;
        sCode := jsDocument.Values['code'].Value;
        sDisplayName := GetTreeNodeDisplayValue(jsDocument);
        if sDisplayName = '' then begin
          sDisplayName := m_catalogue.GetNameByCode(sCode);
          if sDisplayName = '' then
            Continue;
        end;
        treeNode := tvBooks.Items.AddObject(treeNode, sDisplayName, TBookTreeNodeData.Create(jsDocument));
        if not m_couchDB.GetChildren(sID, True) then begin
          MessageDlg(m_couchDB.m_sResultString, mtError, [mbOK], 0);
          Exit;
        end;
        jsChildrenCountResponse := TJSONObject.ParseJSONValue(m_couchDB.m_ssResponse.Text) as TJSONObject;
        //m_couchDB.DecodeResponse;
        jlChildrenCountRows := jsChildrenCountResponse.Values['rows'] as TJSONArray;
        if jlChildrenCountRows.Count > 0 then
          tvBooks.Items.AddChild(treeNode, 'dummy');
        jsChildrenCountResponse.Free;
      end;
    end;
    EnablingActions(True);
  finally
    jsResponse.Free;
  end;
end;

{
procedure TMyCouchDBClientForm.ShowBookActionExecute(Sender: TObject);
var
  node: TTreeNode;
  nodeData: TBookTreeNodeData;
begin
  node := tvBooks.Selected;
  if (node = nil) or (node.Data = nil) then
    Exit;
  richDocument.Lines.Clear;
  m_nShift := 0;
  nodeData := TBookTreeNodeData(node.Data);
  if (node.Parent = nil) and not nodeData.m_bFilled and not LoadBookNode(node) then
    Exit;
  node.Expand(True);
  nodeData.m_bFilled := True;
  m_BookNodeInfoList.Clear;
  DisplayNestedDocuments(node);
  m_BookNodeInfoList.Sort(CompareNodePos);
  node.Collapse(True);
  m_ParentDisplayedNode := node;
  EnablingActions(True);
  tvBooks.SetFocus;
end;
}

procedure TMyCouchDBClientForm.QueryActionExecute(Sender: TObject);
begin
  QueryForm := TQueryForm.Create(Application);
  QueryForm.m_couchDB := m_couchDB;
  QueryForm.ShowModal;
  QueryForm.Release;
  QueryForm := nil;
end;

procedure TMyCouchDBClientForm.ClearLogActionExecute(Sender: TObject);
begin
//  memoLog.Lines.Clear;
end;

function TMyCouchDBClientForm.GetPictureName(jsDocument: TJSONObject): string;
var
  jsAttachments: TJSONObject;
  s: string;
  i: Integer;
begin
  Result := '';
  if not Assigned(jsDocument) then
    Exit;
  if jsDocument.Values['code'].Value <> 'I_Illus' then
    Exit;
  jsAttachments := jsDocument.Values['_attachments'] as TJSONObject;
  if not Assigned(jsAttachments) or (jsAttachments.Count = 0) then
    Exit;
  for i := 0 to jsAttachments.Count - 1 do begin
    s := LowerCase(jsAttachments.Pairs[i].JsonString.Value);
    if (Pos('.jpg', s) > 1) or (Pos('.jpeg', s) > 1) then begin
      Result := s;
      Exit;
    end;
  end;
end;

function TMyCouchDBClientForm.LoadPicture(jsDocument: TJSONObject; ps: TStream): string;
var
  _id, sPictureName: string;
begin
  Result := '';
  if (jsDocument = nil) or (ps = nil) then
    Exit;
  sPictureName := GetPictureName(jsDocument);
  if sPictureName = '' then
    Exit;
  _id := jsDocument.Values['_id'].Value;
  if not m_couchDB.DownloadAttachment(_id, sPictureName, ps) then begin
    MessageDlg(m_couchDB.m_sResultString, mtError, [mbOK], 0);
    Exit;
  end;
  Result := sPictureName;
end;

procedure TMyCouchDBClientForm.ShowPictureActionExecute(Sender: TObject);
var
  jpegImage: TJPEGImage;
  ms: TMemoryStream;
  sAttachmentName: string;
begin
  if tvBooks.Selected = nil then
    Exit;
  ms := TMemoryStream.Create;
  try
    sAttachmentName := LoadPicture(TBookTreeNodeData(tvBooks.Selected.Data).m_jsObject, ms);
    if sAttachmentName = '' then
      Exit;
    ShowPictureForm.Caption := sAttachmentName;
    jpegImage := TJPEGImage.Create;
    jpegImage.LoadFromStream(ms);
    jpegImage.DIBNeeded;
    ShowPictureForm.Image1.Picture.Graphic := jpegImage;
    ShowPictureForm.ShowModal;
    jpegImage.Free;
  finally
    ms.Free;
  end;
end;

{
procedure TMyCouchDBClientForm.SaveRichDisplayActionExecute(Sender: TObject);
var
  sMyDataFolder, sID, sRevision, sFileName: string;
  jsDocument: TJSONObject;
  ms: TMemoryStream;
  hClipboard, hRichTextHandle: THandle;
  node: TTreeNode;
  pcSource, pcDest: PChar;
  size, i: Integer;
  richImage: TRichImage;
begin
  node := tvBooks.Selected;
  if node = nil then
    Exit;
  m_RichImages.Clear;
  m_bBuildDocAttachment := True;
  ShowBookActionExecute(Sender);
  m_bBuildDocAttachment := False;
  if m_nShift > 0 then begin
    richDocument.SelStart := 0;
    richDocument.SelLength := MaxInt;
    richDocument.CopyToClipboard;
    if not Clipboard.HasFormat(m_nClipboardRTF) then begin
      MessageDlg('Буфер обмена не содержит данных в формате RTF', mtError, [mbOK], 0);
      Exit;
    end;
    hClipboard := Clipboard.GetAsHandle(m_nClipboardRTF);
    size := GlobalSize(hClipboard);
    hRichTextHandle := GlobalAlloc(GMEM_MOVEABLE, size);
    pcSource := PChar(GlobalLock(hClipboard));
    pcDest := PChar(GlobalLock(hRichTextHandle));
    CopyMemory(pcDest, pcSource, size);
    GlobalUnlock(hClipboard);
    GlobalUnlock(hRichTextHandle);
    m_RichImages.Add(TRichImage.Create(ritText, hRichTextHandle));
    richDocument.Lines.Clear;
    m_nShift := 0;
  end;
  sMyDataFolder := GetAppDataFolder + 'MyCouchDBClient\';
  sFileName := sMyDataFolder + 'doc.zip';
  AbZipper1.FileName := sFileName;
  for i := 0 to m_RichImages.Count - 1 do begin
    richImage := TRichImage(m_RichImages[i]);
    size := GlobalSize(richImage.m_RichImageHandle);
    pcSource := PChar(GlobalLock(richImage.m_RichImageHandle));
    ms := TMemoryStream.Create;
    ms.Write(pcSource^, size);
    ms.Position := 0;
    GlobalUnlock(richImage.m_RichImageHandle);
    if richImage.m_RichImageType = ritText then
      AbZipper1.AddFromStream(Format('doc%.4d.rtf', [i]), ms)
    else
      AbZipper1.AddFromStream(Format('doc%.4d.jpg', [i]), ms);
    ms.Free;
  end;
  AbZipper1.CloseArchive;

  jsDocument := TBookTreeNodeData(node.Data).m_jsObject;
  sID := jsDocument.Values['_id'].Value;
  if not m_couchDB.GetDocRevision(sID, sRevision) then begin
    MessageDlg(m_couchDB.m_sResultString, mtError, [mbOK], 0);
    Exit;
  end;
  if not m_couchDB.UploadAttachment(sID, sRevision, sFileName) then begin
    MessageDlg(m_couchDB.m_sResultString, mtError, [mbOK], 0);
    Exit;
  end;
  DeleteFile(sFileName);
  if not m_couchDB.GetDocument(sID) then begin
    MessageDlg(m_couchDB.m_sResultString, mtError, [mbOK], 0);
    Exit;
  end;
  jsDocument.Free;
  jsDocument := TJSONObject(TlkJSON.ParseText(m_couchDB.m_ssResponse.Text));
  node.Data := TBookTreeNodeData.Create(jsDocument);
  tvBooksChange(Sender, node);
  m_couchDB.DecodeResponse;
  MessageDlg(Format('Тело документа "%s" успешно сохранено как вложение', [tvBooks.Selected.Text]),
      mtInformation, [mbOK], 0);
end;
}

type
  TObjRec = class
    count, code, loc, color: Integer;
    name: string;
    constructor Create;
  end;
  TAttrRec = class
    attrNum: Integer;
    tag: Id_Tag;
    name: string;
    attrItem: TNamedItem;
    constructor Create;
  end;

constructor TObjRec.Create;
begin
    count := 0;
    code := 0;
    loc := 0;
    color := 0;
    name := '';
end;

constructor TAttrRec.Create;
begin
    attrNum := 0;
    tag := Id_Tag(0);
    name := '';
    attrItem := nil;
end;

function InsertAttributes(jsProperties: TJSONObject; ssAttributes: TStringList): Boolean;
var
  i, j, pdt, intValue, code: Integer;
  dValue: System.Double;
  jbField: TJSONValue;
  jlField: TJSONArray;
  jsChildProperties: TJSONObject;
  sAttrName, sValue: string;
  attrRec: TAttrRec;
  attrItem: TAttributeItem;
  multiByteStr: TShortStr;
begin
  for i := 0 to jsProperties.Count - 1 do begin
    sAttrName := jsProperties.Pairs[i].JsonString.Value;
    if sAttrName = 'guID' then begin
      dm_Put_String(999, PAnsiChar(AnsiString(jsProperties.Values['guID'].Value)));
      Continue;
    end;
    jbField := jsProperties.Values[sAttrName];
    if ssAttributes.IndexOf(sAttrName) < 0 then
      Continue;
    attrRec := TAttrRec(ssAttributes.Objects[ssAttributes.IndexOf(sAttrName)]);
    attrItem := nil;
    if attrRec.attrItem <> nil then
      if attrRec.attrItem is TAttributeItem then
        attrItem := attrRec.attrItem as TAttributeItem;
    if jbField is TJSONNumber then begin
      if attrItem = nil then
        Continue;
      if (attrItem.sValueType = 'integer') or (attrItem.sValueType = 'enumeration') then begin
        if System.Integer.TryParse(jbField.Value, intValue) then
          case attrRec.tag of
            _byte: dm_Put_Byte(attrRec.attrNum, intValue);
            _word: dm_Put_Word(attrRec.attrNum, intValue);
            _int: dm_Put_Int(attrRec.attrNum, intValue);
            _long: dm_Put_Long(attrRec.attrNum, intValue);
            _dBase: dm_Put_dBase(attrRec.attrNum, intValue);
          end;
      end
      else if attrItem.sValueType = 'real' then begin
        dValue := (jbField as TJSONNumber).AsDouble;
        case attrRec.tag of
          _float, _real: dm_Put_Real(attrRec.attrNum, dValue);
          _angle: dm_Put_Angle(attrRec.attrNum, dValue);
          _double: dm_Put_Double(attrRec.attrNum, dValue);
        end;
      end;
    end
    else if jbField is TJSONTrue then begin
      dm_Put_Byte(attrRec.attrNum, 1);
    end
    else if jbField is TJSONFalse then begin
      dm_Put_Byte(attrRec.attrNum, 0);
    end
    else if jbField is TJSONString then begin
      case attrRec.tag of
        _string, _latin1: begin
          WideCharToMultiByte(CP_OEMCP, 0, PWideChar(WideString(jbField.Value)), -1,
              multiByteStr, SizeOf(TShortStr), PAnsiChar(0), PBOOL(0));
          dm_Put_String(attrRec.attrNum, multiByteStr);
        end;
        _text, _unicode: begin
          dm_Put_Text(attrRec.attrNum, jbField.Value);
        end;
      end;
    end
    else if jbField is TJSONArray then begin
      jlField := jbField as TJSONArray;
      if jlField.Count = 0 then
        Continue;
      if jlField.Items[0] is TJSONNumber then begin
        sValue := '';
        for j := 0 to jlField.Count - 1 do begin
          if j > 0 then
            sValue := sValue + ',';
          sValue := Format('%s%d', [sValue, (jlField.Items[j] as TJSONNumber).AsInt]);
        end;
        dm_Put_String(attrRec.attrNum, PAnsiChar(AnsiString(sValue)));
      end
      else if jlField.Items[0] is TJSONString then begin
        sValue := '';
        for j := 0 to jlField.Count - 1 do begin
          if j > 0 then
            sValue := sValue + ',';
          Val(jlField.Items[j].Value, intValue, code);
          sValue := Format('%s%d', [sValue, intValue]);
        end;
        dm_Put_String(attrRec.attrNum, PAnsiChar(AnsiString(sValue)));
      end
      else if jlField.Items[0] is TJSONObject then begin
        for j := 0 to jlField.Count - 1 do begin
          jsChildProperties := jlField.Items[j] as TJSONObject;
          pdt := dm_Add_DataType(attrRec.attrNum, nil);
          dm_Goto_Node(pdt);
          InsertAttributes(jsChildProperties, ssAttributes);
          dm_Goto_Upper;
        end;
      end;
    end
    else if jbField is TJSONObject then begin
      jsChildProperties := jbField as TJSONObject;
      pdt := dm_Add_DataType(attrRec.attrNum, nil);
      dm_Goto_Node(pdt);
      InsertAttributes(jsChildProperties, ssAttributes);
      dm_Goto_Upper;
    end;
  end;
  Result := True;
end;

function TMyCouchDBClientForm.InsertFeatureCollectionInDM(jsFeatureCollection: TJSONObject;
    sMapName: string; var sError: string): Boolean;
var
//  pcPath, pcDir, pcName: TPathStr;
  sObjName, sIdxName, sCode, sGeomType, sAttrName, sRef, sID, sAssocName: string;
  bmin, lmin, bmax, lmax, x, y, dTemp: Double;
  singleTemp: Single;
  jlBBox, jlFeatures, jlCoordinates, jlLineString, jlPolygon, jlFeatureAssociations: TJSONArray;
  jsFeature, jsGeometry, jsProperties, jsAssociation, jsMaps, jsMap: TJSONObject;
  jbField: TJSONValue;
  ssObjects, ssAttributes: TStringList;
  i, j, k, iPos, index, nSize, iAssociation, offset, offset1, offset2, nScale, code: Integer;
  objRec: TObjRec;
  attrRec: TAttrRec;
  pcBuffer: TShortStr;
  sLogName: string;
  point: TPoint;
  pPolyLine: PLLine;
  attrItem: TAttributeItem;
  namedItem: TNamedItem;
  offsetsList: TKeyIValueList;
  p1, p2: TPoint;
  bStop: Boolean;
begin
  Result := False;
  if (jsFeatureCollection = nil) or (sMapName = '') then
    Exit;

  // Формирование списка классов объектов
  sObjName := AnsiReplaceStr(GetBinDir, '\bin', '\obj\' + m_sClassifier + '.obj');
  if not Obj_Open(PAnsiChar(AnsiString(sObjName))) then begin
    sError := Format('Не удалось открыть файл %s', [sObjName]);
    Exit;
  end;
  ssObjects := TStringList.Create;
  for i := 1 to Obj_Count do begin
    objRec := TObjRec.Create;
    obj_Item(i, objRec.code, objRec.loc, objRec.color, pcBuffer);
    objRec.name := pcBuffer;
    iPos := Pos('/', objRec.name);
    if iPos > 0 then
      ssObjects.AddObject(AnsiLeftStr(objRec.name, iPos - 1), objRec);
   end;
  ssObjects.Sort;
  Obj_Close;

  // Формирование списка атрибутов
  sIdxName := AnsiReplaceStr(GetBinDir, '\bin', '\obj\' + m_sClassifier + '.idx');
  if not idx_Open(PAnsiChar(AnsiString(sIdxName))) then begin
    sError := Format('Не удалось открыть файл %s', [sIdxName]);
    Exit;
  end;
  ssAttributes := TStringList.Create;
  for i := 1 to idx_Count do begin
    attrRec := TAttrRec.Create;
    attrRec.attrNum := idx_Item(i, attrRec.tag, pcBuffer);
    attrRec.name := pcBuffer;
    iPos := Pos('/', attrRec.name);
    if iPos > 0 then begin
      sAttrName := AnsiLeftStr(attrRec.name, iPos - 1);
      attrRec.attrItem := m_catalogue.items.GetItemByName(sAttrName) as TNamedItem;
      if attrRec.attrItem <> nil then
        ssAttributes.AddObject(sAttrName, attrRec)
      else
        attrRec.Free;
    end
    else
      attrRec.Free;
  end;
  ssAttributes.Sort;
  idx_Close;
  // Создание карты
  jlBBox := jsFeatureCollection.Values['bbox'] as TJSONArray;
  lmin := (jlBBox.Items[0] as TJSONNumber).AsDouble / 180 * Pi;
  bmin := (jlBBox.Items[1] as TJSONNumber).AsDouble / 180 * Pi;
  lmax := (jlBBox.Items[2] as TJSONNumber).AsDouble / 180 * Pi;
  bmax := (jlBBox.Items[3] as TJSONNumber).AsDouble / 180 * Pi;
  if FileExists(sMapName) then
    DeleteFile(sMapName);

  /////////////////////////////////////////////////
  // Получение масштаба карты
  nScale := 50000;
  jsMaps := m_jsDocStyles.Values['Maps'] as TJSONObject;
  if jsMaps <> nil then begin
    jsMap := jsMaps.Values[m_sBookCode] as TJSONObject;
    if jsMap = nil then begin
      sError := Format('Объект %s отсутствует в секции Maps файла doc_styles.json', [m_sBookCode]);
      Exit;
    end;
    nScale := (jsMap.Values['scaleDenom'] as TJSONNumber).AsInt;
  end;
  /////////////////////////////////////////////////

  if not merc_Create(PAnsiChar(AnsiString(sMapName)), PAnsiChar(AnsiString(sObjName)), bmin, lmin, bmax, lmax,
      (bmin + bmax) / 2, 9, nScale) then
    Exit;

  offsetsList := TKeyIValueList.Create;
  dm_Open(PAnsiChar(AnsiString(sMapName)), true);
  jlFeatures := jsFeatureCollection.Values['features'] as TJSONArray;
  for i := 0 to jlFeatures.Count - 1 do begin
    jsFeature := jlFeatures.Items[i] as TJSONObject;
    sCode := (jsFeature.Values['properties'] as TJSONObject).Values['code'].Value;
    index := ssObjects.IndexOf(sCode);
    if index < 0 then
      Continue;
    jsGeometry := jsFeature.Values['geometry'] as TJSONObject;
    if jsGeometry = nil then
      Continue;
    sGeomType := jsGeometry.Values['type'].Value;
    objRec := ssObjects.Objects[index] as TObjRec;
    sID := jsFeature.Values['_id'].Value;
    offset := 0;
    if sGeomType = 'Point' then begin
      jlCoordinates := jsGeometry.Values['coordinates'] as TJSONArray;
      if jlCoordinates.Items[0] is TJSONNumber then begin
        y := (jlCoordinates.Items[0] as TJSONNumber).AsDouble / 180 * Pi;
        x := (jlCoordinates.Items[1] as TJSONNumber).AsDouble / 180 * Pi;
      end
      else begin
        Val(ReplaceStr(jlCoordinates.Items[0].Value, ',', '.'), dTemp, code);
        y := dTemp / 180 * Pi;
        Val(ReplaceStr(jlCoordinates.Items[1].Value, ',', '.'), dTemp, code);
        x := dTemp / 180 * Pi;
      end;
      dm_BL_XY(x, y, x, y);
      dm_G_to_L(x, y, point.X, point.Y);
      offset := dm_Add_Sign(objRec.code, point, point, 0, False);
    end
    else if sGeomType = 'LineString' then begin
      jlLineString := jsGeometry.Values['coordinates'] as TJSONArray;
      nSize := SizeOf(SmallInt) + jlLineString.Count * SizeOf(TPoint);
      pPolyLine := PLLine(AllocMem(nSize));
      pPolyLine.N := jlLineString.Count - 1;
      for j := 0 to jlLineString.Count - 1 do begin
        jlCoordinates := jlLineString.Items[j] as TJSONArray;
        if jlCoordinates.Items[0] is TJSONNumber then begin
          y := (jlCoordinates.Items[0] as TJSONNumber).AsDouble / 180 * Pi;
          x := (jlCoordinates.Items[1] as TJSONNumber).AsDouble / 180 * Pi;
        end
        else begin
          Val(ReplaceStr(jlCoordinates.Items[0].Value, ',', '.'), dTemp, code);
          y := dTemp / 180 * Pi;
          Val(ReplaceStr(jlCoordinates.Items[1].Value, ',', '.'), dTemp, code);
          x := dTemp / 180 * Pi;
        end;
        dm_BL_XY(x, y, x, y);
        dm_G_to_L(x, y, pPolyLine.Pol[j].X, pPolyLine.Pol[j].Y);
      end;
      offset := dm_Add_Poly(objRec.code, 2, 0, pPolyLine, False);
      FreeMem(pPolyLine);
    end
    else if sGeomType = 'Polygon' then begin
      jlPolygon := jsGeometry.Values['coordinates'] as TJSONArray;
      for j := 0 to jlPolygon.Count - 1 do begin
        jlLineString := jlPolygon.Items[j] as TJSONArray;
        nSize := SizeOf(SmallInt) + jlLineString.Count * SizeOf(TPoint);
        pPolyLine := PLLine(AllocMem(nSize));
        pPolyLine.N := jlLineString.Count - 1;
        for k := 0 to jlLineString.Count - 1 do begin
          jlCoordinates := jlLineString.Items[k] as TJSONArray;
          if jlCoordinates.Items[0] is TJSONNumber then begin
            y := (jlCoordinates.Items[0] as TJSONNumber).AsDouble / 180 * Pi;
            x := (jlCoordinates.Items[1] as TJSONNumber).AsDouble / 180 * Pi;
          end
          else begin
            Val(ReplaceStr(jlCoordinates.Items[0].Value, ',', '.'), dTemp, code);
            y := dTemp / 180 * Pi;
            Val(ReplaceStr(jlCoordinates.Items[1].Value, ',', '.'), dTemp, code);
            x := dTemp / 180 * Pi;
          end;
          dm_BL_XY(x, y, x, y);
          dm_G_to_L(x, y, pPolyLine.Pol[k].X, pPolyLine.Pol[k].Y);
        end;
        offset := dm_Add_Poly(objRec.code, 3, 0, pPolyLine, j = 1);
        FreeMem(pPolyLine);
      end;
      if jlPolygon.Count > 1 then
        dm_Goto_upper;
    end
    else if sGeomType = 'NoCoordinates' then begin
      offset := dm_Add_Object(objRec.code, 50, 0, nil, nil, nil, False);
      // Установим габаритный прямоугольник объекта
      jlBBox := jsFeature.Values['bbox'] as TJSONArray;
      if (jlBBox <> nil) and (jlBBox.Count = 4) then begin
        if jlBBox.Items[0] is TJSONNumber then begin
          lmin := (jlBBox.Items[0] as TJSONNumber).AsDouble / 180 * Pi;
          bmin := (jlBBox.Items[1] as TJSONNumber).AsDouble / 180 * Pi;
          lmax := (jlBBox.Items[2] as TJSONNumber).AsDouble / 180 * Pi;
          bmax := (jlBBox.Items[3] as TJSONNumber).AsDouble / 180 * Pi;
        end
        else begin
          Val(ReplaceStr(jlBBox.Items[0].Value, ',', '.'), dTemp, code);
          lmin := dTemp / 180 * Pi;
          Val(ReplaceStr(jlBBox.Items[1].Value, ',', '.'), dTemp, code);
          bmin := dTemp / 180 * Pi;
          Val(ReplaceStr(jlBBox.Items[2].Value, ',', '.'), dTemp, code);
          lmax := dTemp / 180 * Pi;
          Val(ReplaceStr(jlBBox.Items[3].Value, ',', '.'), dTemp, code);
          bmax := dTemp / 180 * Pi;
        end;
        y := lmin;
        x := bmax;
        dm_BL_XY(x, y, x, y);
        dm_G_to_L(x, y, p1.X, p1.Y);
        y := lmax;
        x := bmin;
        dm_BL_XY(x, y, x, y);
        dm_G_to_L(x, y, p2.X, p2.Y);
        dm_Set_Bound(p1, p2);
      end;
    end
    else if sGeomType = 'Info' then begin
      offset := dm_Add_Object(objRec.code, 10, 0, nil, nil, nil, False);
    end;
    if offset <> 0 then
      offsetsList.Add(TKeyIValue.Create(sID, offset));
    jsProperties := jsFeature.Values['properties'] as TJSONObject;
    if sID = '2222-6DDE40D8-ACD2-4169-BB2A-E68FA07CC586' then
      bStop := True;
    InsertAttributes(jsProperties, ssAttributes);
  end;
  offsetsList.Sort(CompareKeyIValueItems);

  // Добавление связей
  for i := 0 to jlFeatures.Count - 1 do begin
    jsFeature := jlFeatures.Items[i] as TJSONObject;
    jsProperties := jsFeature.Values['properties'] as TJSONObject;
    jlFeatureAssociations := jsProperties.Values['featureAssociations'] as TJSONArray;
    if (jlFeatureAssociations = nil) or (jlFeatureAssociations.Count = 0) then
      Continue;
    sID := jsFeature.Values['_id'].Value;
    offset1 := offsetsList.GetIValueByKey(sID);
    for iAssociation := 0 to jlFeatureAssociations.Count - 1 do begin
      jsAssociation := jlFeatureAssociations.Items[iAssociation] as TJSONObject;
      if jsAssociation.Values['ref'] = nil then
        Continue;
      sAssocName := jsAssociation.Values['associationCode'].Value;
      iPos := Pos('$', sAssocName);
      if iPos = 0 then
        Continue;
      sAssocName := MidStr(sAssocName, iPos + 1, Length(sAssocName) - iPos);
      sRef := jsAssociation.Values['ref'].Value;
      offset2 := offsetsList.GetIValueByKey(sRef);
      dm_link_objects(offset1, offset2, 0, PAnsiChar(AnsiString(sAssocName)));
    end;
  end;

  offsetsList.Free;
  dm_Done;
  DmxActiveX1.Insert_Map(sMapName);

  for i := 0 to ssAttributes.Count - 1 do
    TAttrRec(ssAttributes.Objects[i]).Free;
  ssAttributes.Free;
  for i := 0 to ssObjects.Count - 1 do
    TObjRec(ssObjects.Objects[i]).Free;
  ssObjects.Free;

  Result := True;
end;

{
procedure TMyCouchDBClientForm.ShowAttachmentActionExecute(
  Sender: TObject);
var
  node: TTreeNode;
begin
  node := tvBooks.Selected;
  if node = nil then
    Exit;
  ShowAttachment(TBookTreeNodeData(node.Data).m_jsObject);
end;
}

procedure TMyCouchDBClientForm.AboutActionExecute(Sender: TObject);
begin
  AboutForm.ShowModal;
end;

procedure TMyCouchDBClientForm.MapOtionsActionExecute(Sender: TObject);
begin
  DmxActiveX1.dlg_Options;
end;

procedure TMyCouchDBClientForm.ShowMapActionExecute(Sender: TObject);
var
  jsFeatureCollection: TJSONObject;
  sFileName, sError, sAdmNo: string;
begin
  sAdmNo := GetAdmNo;
  if sAdmNo = '' then begin
    MessageDlg('Не удалось определить адмиралтейский номер текущего пособия', mtError, [mbOK], 0);
    Exit;
  end;
  jsFeatureCollection := nil;
  m_sMapFile := GetAppDataFolder + 'MyCouchDBClient\' + sAdmNo + '.dm';
  try
    if not FileExists(m_sMapFile) then begin
      jsFeatureCollection := TJSONObject.Create;
      if not m_couchDB.GetBookFeatureCollection(sAdmNo, jsFeatureCollection, sError) then begin
        MessageDlg(sError, mtError, [mbOK], 0);
        Exit;
      end;
      if (jsFeatureCollection.Values['features'] as TJSONArray).Count = 0 then begin
        MessageDlg(Format('Отсутствуют геообъекты у пособия %s', [sAdmNo]),
            mtError, [mbOK], 0);
        Exit;
      end;
      if not InsertFeatureCollectionInDM(jsFeatureCollection, m_sMapFile, sError) then begin
        MessageDlg(Format('Ошибка при отображении объектов на карте: %s', [sError]),
            mtError, [mbOK], 0);
        Exit;
      end;
      dm_Recolor(PAnsiChar(AnsiString(m_sMapFile)));
    end;
    DmxActiveX1.Insert_Map(m_sMapFile);
    if chbxSatelliteOn.Checked then begin
      DmxActiveX1.Exec('#sasCache', m_sCacheDir);
      DmxActiveX1.Exec('#sasChart', m_sSasChart);
    end;
    DmxActiveX1.Show_Window(1, 1, 0, 0);
    EnablingActions(True);
  finally
    jsFeatureCollection.Free;
  end;
end;

procedure TMyCouchDBClientForm.CompressDBActionExecute(Sender: TObject);
begin
  if MessageDlg('При выполнении сжатия старые версии объектов будут удалены. Продолжить операцию?',
      mtConfirmation, [mbYes, mbNo], 0) = mrNo then
    Exit;
  if m_couchDB.Compact(True) then
    MessageDlg('База успешно сжата', mtInformation, [mbOK], 0)
  else
    MessageDlg(Format('Ошибка при сжатии базы: %s', [m_couchDB.m_sResultString]),
        mtError, [mbOK], 0);
end;

function TMyCouchDBClientForm.GetAdmNo: string;
var
  node: TTreeNode;
  jsDocument, jsAttributes: TJSONObject;
begin
  Result := '';
  node := tvBooks.Selected;
  if node = nil then
    Exit;
  while node.Parent <> nil do
    node := node.Parent;
  if node.Data = nil then
    Exit;
  jsDocument := TBookTreeNodeData(Node.Data).m_jsObject;
  jsAttributes := jsDocument.Values['attributes'] as TJSONObject;
  if jsAttributes = nil then
    Exit;
  if jsAttributes.Values['admNom'] = nil then
    Exit;
  Result := jsAttributes.Values['admNom'].Value;
end;

constructor TGeoInfo.Create(_sGUID: string);
begin
  sGUID := _sGUID;
  nId := 0;
  nOffset := 0;
  jsGeo := nil;
  jsAlpha := nil;
  infoNodes := TObjectList.Create(False);
  nCurrentInfoNode := -1;
end;

destructor TGeoInfo.Destroy;
begin
  jsGeo.Free;
  jsAlpha.Free;
  infoNodes.Free;
end;

// Добавление guID, номеров и смещений в массив связанных геообъектов
function AddIdsToObjectList(ptr, id, lev: Longint): Boolean; stdcall;
var
  i, index: Integer;
  pcBuffer: ShortString;
  geoInfo: TGeoInfo;
begin
  Result := False;
  if (id = 0) or (lev <> 2) then
    Exit;
  dm_Get_String(999, SizeOf(ShortString), pcBuffer);
  index := MyCouchDBClientForm.m_ConnectedGeoObjects.GetIndexByKey(pcBuffer);
  if index < 0 then
    Exit;
  geoInfo := TGeoInfo(MyCouchDBClientForm.m_ConnectedGeoObjects[index]);
  geoInfo.nId := id;
  geoInfo.nOffset := ptr;
end;

function CompareSNO(List: TStringList; Index1, Index2: Integer): Integer;
var
  nomRus1, nomRus2, nomRusAdd1, nomRusAdd2, code, dotPos: integer;
  sNomRus: string;
  infoGeo: TGeoInfo;
  jsProperties: TJSONObject;
begin
  Result := 0;
  infoGeo := List.Objects[Index1] as TGeoInfo;
  jsProperties := infoGeo.jsGeo.Values['properties'] as TJSONObject;
  if jsProperties = nil then
    Exit;
  if jsProperties.Values['nomRus'] = nil then
    Exit;
  sNomRus := jsProperties.Values['nomRus'].Value;
  dotPos := Pos('.', sNomRus);
  if dotPos > 0 then begin
    Val(LeftStr(sNomRus, dotPos - 1), nomRus1, code);
    Val(MidStr(sNomRus, dotPos + 1, Length(sNomRus)), nomRusAdd1, code);
  end
  else begin
    Val(sNomRus, nomRus1, code);
    nomRusAdd1 := 0;
  end;
  infoGeo := List.Objects[Index2] as TGeoInfo;
  jsProperties := infoGeo.jsGeo.Values['properties'] as TJSONObject;
  if jsProperties = nil then
    Exit;
  if jsProperties.Values['nomRus'] = nil then
    Exit;
  sNomRus := jsProperties.Values['nomRus'].Value;
  dotPos := Pos('.', sNomRus);
  if dotPos > 0 then begin
    Val(LeftStr(sNomRus, dotPos - 1), nomRus2, code);
    Val(MidStr(sNomRus, dotPos + 1, Length(sNomRus)), nomRusAdd2, code);
  end
  else begin
    Val(sNomRus, nomRus2, code);
    nomRusAdd2 := 0;
  end;
  if nomRus1 < nomRus2 then
    Result := -1
  else if nomRus1 > nomRus2 then
    Result := 1
  else begin
    if nomRusAdd1 < nomRusAdd2 then
      Result := -1
    else if nomRusAdd1 > nomRusAdd2 then
      Result := 1
  end;
end;

procedure TMyCouchDBClientForm.ShowConnectedGeoActionExecute(Sender: TObject);
var
  node: TTreeNode;
  jsGeo: TJSONObject;
  ssGeo: TStringList;
  i, j, iCurGeo, index: Integer;
  sValue, sCode, sGUID: string;
  geoInfo: TGeoInfo;
  nodeData: TBookTreeNodeData;
  jlConnectedGeoObjects, jlAlphaObjects: TJSONArray;
  sMyDataFolder, sLogFile: string;
  ssGeoList: TStringList;
  bStop: Boolean;
begin
  node := tvBooks.Selected;
  if node = nil then
    Exit;
  while node.Parent <> nil do
    node := node.Parent;
  ClearGeoRefsInNodes(node);
  lbxConnectedGeo.Clear;
  pnOneOfConnectedInfo.Caption := '';
  m_ConnectedGeoObjects.Free;
  m_ConnectedGeoObjects := TGeoInfoList.Create;
  jlConnectedGeoObjects := TJSONArray.Create;
  ssGeo := TStringList.Create;
  jlAlphaObjects := TJSONArray.Create;
  try
    if not m_couchDB.GetAlphaObjects(m_sAdmNo, jlAlphaObjects) then begin
      MessageDlg(Format('Ошибка при получении алфавитного указателя пособия %s: %s',
          [m_sAdmNo, m_couchDB.m_sResultString]), mtError, [mbOK], 0);
      Exit;
    end;
    DmxActiveX1.Exec('Selection', '-1');
    node.Expand(True);
    if not GetConnectedGeoObjects(node, ssGeo, jlAlphaObjects) or (ssGeo.Count = 0) then
      Exit;
    m_ConnectedGeoObjects.Sort(CompareGeoInfo);
    ssGeo.Sort;
    if not m_couchDB.GetBookObjects(geoType, ssGeo, jlConnectedGeoObjects) then begin
      MessageDlg(m_couchDB.m_sResultString, mtError, [mbOK], 0);
      Exit;
    end;
    if jlConnectedGeoObjects.Count = 0 then begin
      MessageDlg('Связанных геообъектов в базе не обнаружено', mtError, [mbOK], 0);
      Exit;
    end;
    // Построение списка геообъектов lbxConnectedGeo по массиву jlConnectedGeoObjects
    for i := 0 to jlConnectedGeoObjects.Count - 1 do begin
      jsGeo := jlConnectedGeoObjects.Items[i] as TJSONObject;
      sGUID := (jsGeo.Values['properties'] as TJSONObject).Values['guID'].Value;
{
      for j := 0 to m_ConnectedGeoObjects.Count - 1 do begin
        geoInfo := m_ConnectedGeoObjects[j] as TGeoInfo;
        if geoInfo.sGUID = sGUID then begin
          geoInfo.jsGeo := CreateCopyJS(jsGeo, '', '') as TJSONObject;
          System.Break;
        end;
      end;
}
      index := m_ConnectedGeoObjects.GetIndexByKey(sGUID);
      if index >= 0 then begin
        geoInfo := m_ConnectedGeoObjects[index] as TGeoInfo;
        geoInfo.jsGeo := CreateCopyJS(jsGeo, '', '') as TJSONObject;
      end;
    end;
    ssGeoList := TStringList.Create;
    for i := 0 to m_ConnectedGeoObjects.Count - 1 do begin
      geoInfo := m_ConnectedGeoObjects[i] as TGeoInfo;
      if (geoInfo.sGUID = '341C136F-53E9-4F63-8A38-77BBAEACA16D') or (geoInfo.sGUID = '8D608F38-7DB9-4202-BAB3-EB57749EE2C3') then
        bStop := True;
      geoInfo.nCurrentInfoNode := 0;
      sValue := '';
      if geoInfo.jsAlpha <> nil then
        sValue := GetDisplayValue(geoInfo.jsAlpha, 0);
      if (sValue = '') and (geoInfo.jsGeo <> nil) then
        sValue := GetDisplayValue(geoInfo.jsGeo, 0);
      if sValue <> '' then
        ssGeoList.AddObject(sValue, geoInfo)
      else begin
        if geoInfo.jsGeo <> nil then
          sCode := (geoInfo.jsGeo.Values['properties'] as TJSONObject).Values['code'].Value
        else if geoInfo.jsAlpha <> nil then
          sCode := geoInfo.jsAlpha.Values['code'].Value;
        ssGeoList.AddObject(m_catalogue.GetNameByCode(sCode), geoInfo);
      end;
    end;
//    if m_sBookCode = 'I_AidNavsDesc' then
    if m_sBookCode = 'I_LitSig' then
      ssGeoList.CustomSort(CompareSNO)
    else
      ssGeoList.Sort;
    lbxConnectedGeo.Items := ssGeoList;
    lbxConnectedGeo.Invalidate;
    // Формирование обратных ссылок из инфообъектов на связанные геообъекты
    for i := 0 to lbxConnectedGeo.Count - 1 do begin
      geoInfo := lbxConnectedGeo.Items.Objects[i] as TGeoInfo;
      for j := 0 to geoInfo.infoNodes.Count - 1 do begin
        nodeData := TBookTreeNodeData((geoInfo.infoNodes[j] as TTreeNode).Data);
        iCurGeo := Length(nodeData.m_aConnectedGeo);
        SetLength(nodeData.m_aConnectedGeo, iCurGeo + 1);
        nodeData.m_aConnectedGeo[iCurGeo] := i;
      end;
    end;
    dm_Open(PAnsiChar(AnsiString(m_sMapFile)), False);
    dm_Execute2(AddIdsToObjectList);
    dm_Done;
    DmxActiveX1.isMoving := True;
    // Построение выборки на карте по смещениям геообъектов
    for i := 0 to lbxConnectedGeo.Count - 1 do
      DmxActiveX1.Exec('Selection', Format('%d', [TGeoInfo(lbxConnectedGeo.Items.Objects[i]).nOffset]));
    DmxActiveX1.isMoving := False;
    DmxActiveX1.Show_Window(1, 1, 0, 0);
  finally
    jlAlphaObjects.Free;
    jlConnectedGeoObjects.Free;
    node.Collapse(True);
    ssGeo.Free;
  end;
end;

// Вовращает массив идентификаторов геообъектов, связанных с узлом дерева и его
// дочерними узлами
function TMyCouchDBClientForm.GetConnectedGeoObjects(node: TTreeNode;
    ssConnectedGeoObjects: TStrings; jlAlphaObjects: TJSONArray): Boolean;
var
  jsDocument: TJSONObject;
  i: Integer;
begin
  Result := False;
  if (node = nil) or (ssConnectedGeoObjects = nil) then
    Exit;
  if node.Data = nil then
    Exit;
  jsDocument := TBookTreeNodeData(node.Data).m_jsObject;
  GetConnectedGeoObjects(node, jsDocument, ssConnectedGeoObjects, jlAlphaObjects);
  for i := 0 to node.Count - 1 do
    GetConnectedGeoObjects(node.Item[i], ssConnectedGeoObjects, jlAlphaObjects);
  Result := True;
end;

// Вовращает массив идентификаторов геообъектов, связанных с info-объектом
function TMyCouchDBClientForm.GetConnectedGeoObjects(node: TTreeNode; jsDocument: TJSONObject;
    ssConnectedGeoObjects: TStrings; jlAlphaObjects: TJSONArray): Boolean;
var
  jlFeatureAssociations, jlBookConnections, jlAlphaAssociations: TJSONArray;
  jsFeatureAssociation, jsGeoConnections, jsGeoConnection, jsAlphaObject,
      jsAlphaAssociation: TJSONObject;
  i, j, index, iConnection, iAlpha: Integer;
  sID, sCode, sAssocCode, sGeo, sInfo: string;
  geoInfo: TGeoInfo;
begin
  Result := False;
  if (jsDocument = nil) or (jsDocument.Values['code'] = nil) or
      (ssConnectedGeoObjects = nil) or (m_jsDocStyles = nil) then
    Exit;
  jlFeatureAssociations := jsDocument.Values['featureAssociations'] as TJSONArray;
  if (jlFeatureAssociations = nil) or (jlFeatureAssociations.Count = 0) then
    Exit;
  jsGeoConnections := m_jsDocStyles.Values['GeoConnections'] as TJSONObject;
  if jsGeoConnections = nil then
    Exit;
  if m_sBookCode = '' then
    Exit;
  jlBookConnections := jsGeoConnections.Values[m_sBookCode] as TJSONArray;
  if (jlBookConnections = nil) or (jlBookConnections.Count = 0) then
    Exit;
  sCode := jsDocument.Values['code'].Value;
  for iConnection := 0 to jlBookConnections.Count - 1 do begin
    jsGeoConnection := jlBookConnections.Items[iConnection] as TJSONObject;
    sInfo := jsGeoConnection.Values['info'].Value;
    if (sInfo <> '*') and (sInfo <> sCode) then
      Continue;
    for i := 0 to jlFeatureAssociations.Count - 1 do begin
      jsFeatureAssociation := jlFeatureAssociations.Items[i] as TJSONObject;
      if (jsFeatureAssociation.Values['associationCode'] = nil) then
        Continue;
      sAssocCode := jsFeatureAssociation.Values['associationCode'].Value;
      if not AnsiEndsStr(jsGeoConnection.Values['association'].Value, sAssocCode) then
        Continue;
      sGeo := jsGeoConnection.Values['geo'].Value;
      if (sGeo <> '*') and not AnsiStartsStr(sGeo, sAssocCode) then
        Continue;
      sID := jsFeatureAssociation.Values['rref'].Value;
      index := ssConnectedGeoObjects.IndexOf(sID);
      if index < 0 then begin
        ssConnectedGeoObjects.Add(sID);
        geoInfo := TGeoInfo.Create(AnsiReplaceStr(sID, m_sAdmNo + '-', ''));
        m_ConnectedGeoObjects.Add(geoInfo);
      end
      else
        geoInfo := m_ConnectedGeoObjects[index] as TGeoInfo;
      geoInfo.infoNodes.Add(node);
    end;
//    m_ConnectedGeoObjects.Sort(CompareGeoInfo);
  end;
  if (jlAlphaObjects <> nil) and (jlAlphaObjects.Count > 0) then begin
    for i := 0 to jlFeatureAssociations.Count - 1 do begin
      jsFeatureAssociation := jlFeatureAssociations.Items[i] as TJSONObject;
      if (jsFeatureAssociation.Values['associationCode'] = nil) then
        Continue;
      sAssocCode := jsFeatureAssociation.Values['associationCode'].Value;
      if not AnsiStartsStr('I_AlphObj',sAssocCode) then
        Continue;
      sID := jsFeatureAssociation.Values['rref'].Value;
      for iAlpha := 0 to jlAlphaObjects.Count - 1 do begin
        jsAlphaObject := jlAlphaObjects.Items[iAlpha] as TJSONObject;
        if jsAlphaObject.Values['_id'].Value <> sID then
          Continue;
        jlAlphaAssociations := jsAlphaObject.Values['featureAssociations'] as TJSONArray;
        if jlAlphaAssociations = nil then
          Continue;
        for j := 0 to jlAlphaAssociations.Count - 1 do begin
          jsAlphaAssociation := jlAlphaAssociations.Items[j] as TJSONObject;
          sAssocCode := jsAlphaAssociation.Values['associationCode'].Value;
          if AnsiEndsStr('geoAlph', sAssocCode) then begin
            sID := jsAlphaAssociation.Values['rref'].Value;
            System.Break;
          end;
        end;
        index := ssConnectedGeoObjects.IndexOf(sID);
        if index < 0 then begin
          ssConnectedGeoObjects.Add(sID);
          geoInfo := TGeoInfo.Create(AnsiReplaceStr(sID, m_sAdmNo + '-', ''));
          m_ConnectedGeoObjects.Add(geoInfo);
        end
        else
          geoInfo := m_ConnectedGeoObjects[index] as TGeoInfo;
        geoInfo.jsAlpha := CreateCopyJS(jsAlphaObject, '') as TJSONObject;
        if (geoInfo.infoNodes.Count = 0) or (geoInfo.infoNodes[geoInfo.infoNodes.Count - 1] <> node) then
          geoInfo.infoNodes.Add(node);
        System.Break;
      end;
    end;
  end;
  Result := True;
end;

function EditReadFromStream(dwCookie: PDWORD; pbBuff: PByte; cb: Longint; pcb: PLongint): DWORD; stdcall;
var
  ss: TStringStream;
begin
  ss := TStringStream(dwCookie);
  pcb^ := ss.Read(pbBuff^, cb);
  Result := 0;
end;

function EditWriteToStream(dwCookie: PDWORD; pbBuff: PByte; cb: Longint; pcb: PLongint): DWORD; stdcall;
var
  ss: TStringStream;
begin
  ss := TStringStream(dwCookie);
  pcb^ := ss.Write(pbBuff^, cb);
  Result := 0;
end;

{
procedure TMyCouchDBClientForm.SwitchHighlightPara(node: TTreeNode; bSwitchOn: Boolean);
var
  sRTFText, sText: string;
  pos1, pos2, iLine, iFirstVisibleLine: Integer;
  ss: TStringStream;
  editStream1: EDITSTREAM;
  nodeData: TBookTreeNodeData;
begin
  if (node = nil) or (node.Data = nil) then
    Exit;
  nodeData := TBookTreeNodeData(node.Data);
  if nodeData.m_nStartPos < 0 then
    Exit;
  richDocument.SelStart := nodeData.m_nStartPos;
  richDocument.SelLength := nodeData.m_nEndPos - nodeData.m_nStartPos + 1;
  ss := TStringStream.Create('');
  try
    editStream1.dwCookie := PDWORD(ss);
    editStream1.dwError := 0;
    editStream1.pfnCallback := @EditWriteToStream;
    richDocument.Perform(EM_STREAMOUT, WPARAM(SF_RTF or SFF_SELECTION), LPARAM(@editStream1));
    sRTFText := ss.DataString;
    ss.Free;
    sRTFText := AnsiReplaceStr(sRTFText, '\highlight0', '');
    sRTFText := AnsiReplaceStr(sRTFText, '\highlight1', '');
    sRTFText := AnsiReplaceStr(sRTFText, '\highlight2', '');
    sRTFText := AnsiReplaceStr(sRTFText, '\red255\green255\blue0;', '');
    sRTFText := AnsiReplaceStr(sRTFText, '\cf2', '');
    if bSwitchOn then begin
      if AnsiContainsStr(sRTFText, '\colortbl') then
        sRTFText := AnsiReplaceStr(sRTFText, '\red0\green0\blue0;', '\red0\green0\blue0;\red255\green255\blue0;')
      else
        sRTFText := AnsiReplaceStr(sRTFText, #$D#$A'\viewkind4', #$7B'\colortbl;\red0\green0\blue0;\red255\green255\blue0;'#$7D#$D#$A'\viewkind4');
      sRTFText := AnsiReplaceStr(sRTFText, '\pard', '\pard\highlight2');
    end;
    ss := TStringStream.Create(sRTFText);
    editStream1.dwCookie := PDWORD(ss);
    editStream1.dwError := 0;
    editStream1.pfnCallback := @EditReadFromStream;
    richDocument.Perform(EM_STREAMIN, WPARAM(SF_RTF or SFF_SELECTION), LPARAM(@editStream1));
    if bSwitchOn then begin
      iFirstVisibleLine := richDocument.Perform(EM_GETFIRSTVISIBLELINE, WPARAM(0), LPARAM(0));
      if m_bScrollToHighlight then begin
        iLine := richDocument.Perform(EM_EXLINEFROMCHAR, WPARAM(0), LPARAM(nodeData.m_nStartPos));
        richDocument.Perform(EM_LINESCROLL, WPARAM(0), LPARAM(iLine - iFirstVisibleLine - 10));
      end
      else
        richDocument.Perform(EM_LINESCROLL, WPARAM(0),
            LPARAM(m_nFirstVisibleLineWhenMouseDown - iFirstVisibleLine));
    end;
  finally
    ss.Free;
  end;
end;
}

procedure TMyCouchDBClientForm.EnablingActions(bEnable: Boolean);
var
  node: TTreeNode;
  jsDocument, jsAttributes, jsAttachments: TJSONObject;
begin
//  SaveRichDisplayAction.Enabled := False;
//  ShowBookAction.Enabled := False;
  ShowPictureAction.Enabled := False;
//  ShowAttachmentAction.Enabled := False;
  ShowMapAction.Enabled := False;
  ShowConnectedGeoAction.Enabled := False;
  SelectGeoAction.Enabled := False;
  chbxSatelliteOn.Enabled := (m_sCacheDir <> '') and DirectoryExists(m_sCacheDir) and (DmxActiveX1.Maps_Count > 0);
  chbxSatelliteOn.Checked := chbxSatelliteOn.Checked and (m_sCacheDir <> '') and DirectoryExists(m_sCacheDir);
  if not bEnable then
    Exit;
  node := tvBooks.Selected;
  if node = nil then
    Exit;
  if node.Data = nil then
    Exit;
  jsDocument := TBookTreeNodeData(node.Data).m_jsObject;
//  SaveRichDisplayAction.Enabled := True;
//  ShowBookAction.Enabled := True;
  jsAttributes := jsDocument.Values['attributes'] as TJSONObject;
  ShowPictureAction.Enabled := (jsAttributes <> nil) and (jsAttributes.Values['PICREP'] <> nil);
  jsAttachments := jsDocument.Values['_attachments'] as TJSONObject;
//  ShowAttachmentAction.Enabled := (jsAttachments <> nil) and (jsAttachments.Values['doc.zip'] <> nil);
  ShowMapAction.Enabled := GetAdmNo <> '';
  SelectGeoAction.Enabled := (DmxActiveX1.Maps_Count > 0) and (DmxActiveX1.OccupeA > 0);
//  ShowConnectedGeoAction.Enabled := (jsDocument <> nil) and (DmxActiveX1.Maps_Count > 0);
  ExportToHTMLAction.Enabled := m_bBookHTMLReady;
  ExportToDOCAction.Enabled := m_bBookHTMLReady;
  ExportToPDFAction.Enabled := m_bBookHTMLReady;
  ShowConnectedGeoAction.Enabled := (m_ParentDisplayedNode <> nil) and
      (m_ParentDisplayedNode.Parent = nil) and (DmxActiveX1.Maps_Count > 0);
  DeleteBookAction.Enabled := node.Parent = nil;
end;

procedure TMyCouchDBClientForm.lbxConnectedGeoClick(Sender: TObject);
var
  geoInfo: TGeoInfo;
  i: Integer;
  sContent: string;
  infoNodeFromGeo: TTreeNode;
  bFound: Boolean;
  dScale: Double;
begin
  if lbxConnectedGeo.ItemIndex < 0 then
    Exit;
  geoInfo := TGeoInfo(lbxConnectedGeo.Items.Objects[lbxConnectedGeo.ItemIndex]);
  if (geoInfo <> nil) and (geoInfo.nOffset > 0) then begin
    dm_Open(PAnsiChar(AnsiString(m_sMapFile)), False);
    dm_Goto_node(geoInfo.nOffset);
    case dm_Get_Local of
      1, 40, 50: dScale := -999;
      else
        dScale := 0;
    end;
    dm_Done;
    DmxActiveX1.OccupeA := geoInfo.nOffset;
    DmxActiveX1.Show_Object(geoInfo.nOffset, dScale);
  end
  else
    DmxActiveX1.OccupeA := 0;
  bFound := False;
  for i := 0 to geoInfo.infoNodes.Count - 1 do
    if geoInfo.infoNodes[i] = tvBooks.Selected then begin
      geoInfo.nCurrentInfoNode := i;
      bFound := True;
      System.Break;
    end;
  if not bFound and (geoInfo.infoNodes.Count > 0) then
    tvBooks.Select(geoInfo.infoNodes[0] as TTreeNode);
  UpdateInfoAndGeoCounters;
  memoGeo.Clear;
  i := 0;
//  if geoInfo.jsGeo <> nil then
//    sContent := geoInfo.jsGeo.ToJSON
//  else
//    sContent := geoInfo.jsAlpha.ToJSON;
//  memoGeo.Lines.Add(UTF8Decode(sContent));
  if geoInfo.jsGeo <> nil then
    sContent := geoInfo.jsGeo.ToString
  else
    sContent := geoInfo.jsAlpha.ToString;
  memoGeo.Lines.Add(sContent);
  memoGeo.Perform(EM_LINESCROLL, WPARAM(0), LPARAM(-memoGeo.Lines.Count));
end;

procedure TMyCouchDBClientForm.lbxConnectedGeoKeyPress(Sender: TObject;
  var Key: Char);
var
  geoInfo: TGeoInfo;
begin
  if lbxConnectedGeo.ItemIndex < 0 then
    Exit;
  if Key <> 'i' then
    Exit;
  geoInfo := TGeoInfo(lbxConnectedGeo.Items.Objects[lbxConnectedGeo.ItemIndex]);
  if (geoInfo <> nil) and (geoInfo.nOffset > 0) then
    DmxActiveX1.dlg_info(m_sMapFile, geoInfo.nOffset);
end;

procedure TMyCouchDBClientForm.ClearCurrentBook;
var
  sMyDataFolder: string;
begin
  m_BookNodeInfoList.Clear;
  m_ParentDisplayedNode := nil;
  lbxConnectedGeo.Clear;
  pnOneOfConnectedInfo.Caption := '';
  m_ConnectedGeoObjects.Free;
  m_ConnectedGeoObjects := TGeoInfoList.Create;
  if DmxActiveX1.Maps_Count > 0 then
    DmxActiveX1.Delete_Map(m_sMapFile);
  m_sMapFile := '';
  m_sAdmNo := '';
  m_sBookCode := '';
//  richDocument.Lines.Clear;
  m_nShift := 0;
  UpdateInfoAndGeoCounters;
  m_bBookHTMLReady := False;
  EnablingActions(False);
end;

{
procedure TMyCouchDBClientForm.tvBooksChanging(Sender: TObject;
  Node: TTreeNode; var AllowChange: Boolean);
begin
  AllowChange := True;
  if (tvBooks.Selected = nil) or (tvBooks.Selected.Data = nil) then
    Exit;
  SwitchHighlightPara(tvBooks.Selected, False);
end;
}

procedure TMyCouchDBClientForm.udConnectedInfoClick(Sender: TObject;
  Button: TUDBtnType);
var
  geoInfo: TGeoInfo;
  node: TTreeNode;
  i, iCurGeo: Integer;
  nodeData: TBookTreeNodeData;
begin
  if lbxConnectedGeo.ItemIndex < 0 then
    Exit;
  geoInfo := TGeoInfo(lbxConnectedGeo.Items.Objects[lbxConnectedGeo.ItemIndex]);
  if Button = btNext then begin
    if geoInfo.nCurrentInfoNode < geoInfo.infoNodes.Count - 1 then
      geoInfo.nCurrentInfoNode := geoInfo.nCurrentInfoNode + 1;
  end
  else begin
    if geoInfo.nCurrentInfoNode > 0 then
      geoInfo.nCurrentInfoNode := geoInfo.nCurrentInfoNode - 1;
  end;
  node := geoInfo.infoNodes[geoInfo.nCurrentInfoNode] as TTreeNode;
  tvBooks.Select(node);
  UpdateInfoAndGeoCounters;
end;

procedure TMyCouchDBClientForm.SelectGeoActionExecute(Sender: TObject);
var
  offset, i, iConnection, pRelation, top, dir, typ, objID, pGeo, iGeoObject: Integer;
  pcBuffer: ShortString;
  sGUID, sID, sCode, sGeo, sInfo, sAssociation, sAssocCode: string;
  ssGeo: TStringList;
  jlBookConnections, jlConnectedGeoObjects, jlFeatureAssociations: TJSONArray;
  jsGeoConnections, jsGeoConnection, jsGeo, jsProperties, jsFeatureAssociation: TJSONObject;
  bFound: Boolean;
  geoInfo: TGeoInfo;
  node: TTreeNode;
begin
  if m_jsDocStyles = nil then
    Exit;
  jsGeoConnections := m_jsDocStyles.Values['GeoConnections'] as TJSONObject;
  if jsGeoConnections = nil then
    Exit;
  if m_sBookCode = '' then
    Exit;
  jlBookConnections := jsGeoConnections.Values[m_sBookCode] as TJSONArray;
  if (jlBookConnections = nil) or (jlBookConnections.Count = 0) then
    Exit;
  offset := DmxActiveX1.OccupeA;
  if offset = 0 then
    Exit;
  dm_Open(PAnsiChar(AnsiString(m_sMapFile)), False);
  ssGeo := TStringList.Create;
  dm_Goto_Node(offset);
  dm_Get_String(999, SizeOf(ShortString), pcBuffer);
  sGUID := pcBuffer;
  sID := m_sAdmNo + '-' + sGUID;
  ssGeo.Add(sID);
  pRelation := dm_frst_relation(offset, top);
  while pRelation > 0 do begin
    objID := dm_get_relation(pRelation, dir, typ, nil, nil, nil);
    if (objID > 0) and (dir = 2) then begin
      pGeo := dm_Jump_id(objID);
      if pGeo > 0 then begin
        dm_Get_String(999, SizeOf(ShortString), pcBuffer);
        sGUID := pcBuffer;
        sID := m_sAdmNo + '-' + sGUID;
        ssGeo.Add(sID);
      end;
      dm_Goto_Node(offset);
    end;
    pRelation := dm_next_relation(pRelation, top);
  end;
  dm_Done;

  jlConnectedGeoObjects := TJSONArray.Create;
  try
    if not m_couchDB.GetBookObjects(geoType, ssGeo, jlConnectedGeoObjects) then begin
      MessageDlg(m_couchDB.m_sResultString, mtError, [mbOK], 0);
      Exit;
    end;
    if jlConnectedGeoObjects.Count = 0 then begin
      MessageDlg('Геообъект в базе не найден', mtError, [mbOK], 0);
      Exit;
    end;
    bFound := False;
    for iGeoObject := 0 to jlConnectedGeoObjects.Count - 1 do begin
      jsGeo := jlConnectedGeoObjects.Items[iGeoObject] as TJSONObject;
      if jsGeo = nil then
        Continue;
      jsProperties := jsGeo.Values['properties'] as TJSONObject;
      if jsProperties = nil then
        Continue;
      jlFeatureAssociations := jsProperties.Values['featureAssociations'] as TJSONArray;
      if (jlFeatureAssociations = nil) or (jlFeatureAssociations.Count = 0) then
        Continue;
      sCode := jsProperties.Values['code'].Value;
      sGUID := jsProperties.Values['guID'].Value;
      for iConnection := 0 to jlBookConnections.Count - 1 do begin
        jsGeoConnection := jlBookConnections.Items[iConnection] as TJSONObject;
        sGeo := jsGeoConnection.Values['geo'].Value;
        if (sGeo <> '*') and (sGeo <> sCode) then
          Continue;
        sInfo := jsGeoConnection.Values['info'].Value;
        sAssociation := jsGeoConnection.Values['association'].Value;
        for i := 0 to jlFeatureAssociations.Count - 1 do begin
          jsFeatureAssociation := jlFeatureAssociations.Items[i] as TJSONObject;
          if (jsFeatureAssociation.Values['associationCode'] = nil) then
            Continue;
          sAssocCode := jsFeatureAssociation.Values['associationCode'].Value;
          if not AnsiEndsStr(sAssociation, sAssocCode) then
            Continue;
          if (sInfo <> '*') and not AnsiStartsStr(sInfo, sAssocCode) then
            Continue;
          bFound := True;
          System.Break;
        end;
        if bFound then
          System.Break;
      end;
      if bFound then
        System.Break;
    end;
    if not bFound then begin
      MessageDlg('Геообъект не имеет связи с текстом книги', mtError, [mbOK], 0);
      Exit;
    end;
    for i := 0 to lbxConnectedGeo.Count - 1 do begin
      geoInfo := TGeoInfo(lbxConnectedGeo.Items.Objects[i]);
      if geoInfo.sGUID = sGUID then begin
        lbxConnectedGeo.ItemIndex := i;
        lbxConnectedGeoClick(Self);
        Exit;
      end;
    end;
    node := tvBooks.Selected;
    if node = nil then
      Exit;
    while node.Parent <> nil do
      node := node.Parent;
    tvBooks.Selected := node;
    ShowConnectedGeoActionExecute(Self);
    for i := 0 to lbxConnectedGeo.Count - 1 do begin
      geoInfo := TGeoInfo(lbxConnectedGeo.Items.Objects[i]);
      if geoInfo.sGUID = sGUID then begin
        lbxConnectedGeo.ItemIndex := i;
        lbxConnectedGeoClick(Self);
        Exit;
      end;
    end;
  finally
    jlConnectedGeoObjects.Free;
    ssGeo.Free;
  end;
end;

procedure TMyCouchDBClientForm.DmxActiveX1Occupe(ASender: TObject; offs,
  id, Code, Loc: Integer; const Name: WideString);
begin
  SelectGeoAction.Enabled := offs > 0;
end;

procedure TMyCouchDBClientForm.ShowHideJSONWindowsActionExecute(
  Sender: TObject);
begin
  if Panel6.Height = 0 then begin
    Panel6.Height := 272;
    ShowHideJSONWindowsAction.Checked := True;
  end
  else begin
    Panel6.Height := 0;
    ShowHideJSONWindowsAction.Checked := False;
  end;
end;

function GetNodeContainingChar(c: Integer; node: TTreeNode): TTreeNode;
var
  nodeData: TBookTreeNodeData;
  i: Integer;
begin
  Result := nil;
  if node = nil then
    Exit;
  nodeData := TBookTreeNodeData(node.Data);
  if nodeData <> nil then begin
    if (nodeData.m_nStartPos <= c) and (nodeData.m_nEndPos >= c) then begin
      Result := node;
      Exit;
    end;
  end;
  for i := 0 to node.Count - 1 do begin
    Result := GetNodeContainingChar(c, node.Item[i]);
    if Result <> nil then
      Exit;
  end;
end;

{
procedure TMyCouchDBClientForm.richDocumentMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  p: TPoint;
  c: Integer;
  node: TTreeNode;
begin
  if m_ParentDisplayedNode = nil then
    Exit;
  p.X := X;
  p.Y := Y;
  c := richDocument.Perform(EM_CHARFROMPOS, WPARAM(0), LPARAM(@p));
//  node := GetNodeContainingChar(c, m_ParentDisplayedNode);
  node := m_BookNodeInfoList.GetNodeByStartPos(c);
  if node <> nil then begin
    m_bScrollToHighlight := False;
    m_nFirstVisibleLineWhenMouseDown := richDocument.Perform(EM_GETFIRSTVISIBLELINE, WPARAM(0), LPARAM(0));
    tvBooks.Selected := node;
    m_bScrollToHighlight := True;
  end;
end;
}

function TMyCouchDBClientForm.IsAncestorOfThisNode(testNode, thisNode: TTreeNode): Boolean;
var
  node: TTreeNode;
begin
  Result := False;
  if (testNode = nil) or (thisNode = nil) then
    Exit;
  node := thisNode;
  while True do begin
    if node = testNode then begin
      Result := True;
      Exit;
    end;
    node := node.Parent;
    if node = nil then
      Exit;
  end;
end;

function TMyCouchDBClientForm.GetTreeNodeDisplayValue(jsDocument: TJSONObject): string;
var
  jsProperties, jsDocs, jsDisplay: TJSONObject;
  jlDisplay: TJSONArray;
  sCode, sAttribute: string;
  i: Integer;
begin
  Result := '';
  if (jsDocument = nil) or (m_jsDocStyles = nil) then
    Exit;
  jsDocs := m_jsDocStyles.Values['docs'] as TJSONObject;
  if jsDocs = nil then
    Exit;
  if jsDocument.Values['code'] = nil then begin
    jsProperties := jsDocument.Values['properties'] as TJSONObject;
    if jsProperties = nil then
      Exit;
    if jsProperties.Values['code'] = nil then
      Exit;
    sCode := jsProperties.Values['code'].Value;
  end
  else
    sCode := jsDocument.Values['code'].Value;
  if jsDocs.Values[sCode] = nil then
    Exit;
  jlDisplay := (jsDocs.Values[sCode] as TJSONObject).Values['display'] as TJSONArray;
  if jlDisplay = nil then
    Exit;
  for i := 0 to jlDisplay.Count - 1 do begin
    jsDisplay := jlDisplay.Items[i] as TJSONObject;
    if jsDisplay.Values['attribute'] = nil then
      Continue;
    if (jsDisplay.Values['where'] <> nil) and ((jsDisplay.Values['where'].Value = 'tree') or
         (jsDisplay.Values['where'].Value = 'everywhere')) then begin
      sAttribute := jsDisplay.Values['attribute'].Value;
      Result := GetDisplayValue(jsDocument, sAttribute);
      Exit;
    end;
  end;
end;

procedure TMyCouchDBClientForm.ConnectionParamsActionExecute(Sender: TObject);
begin
  ConnectionParamsForm := TConnectionParamsForm.Create(Self, m_couchDB);
  if ConnectionParamsForm.ShowModal = mrOK then
    BooksActionExecute(Self);
  ConnectionParamsForm.Release;
  ConnectionParamsForm := nil;
end;

procedure TMyCouchDBClientForm.DeleteBookActionExecute(Sender: TObject);
begin
  if MessageDlg(Format('Книга с адмиралтейским номером %s будет удалена. Подтвердите удаление.',
      [m_sAdmNo]), mtConfirmation, [mbYes, mbNo], 0) = mrNo then
    Exit;
  if not m_couchDB.DeleteBook(m_sAdmNo) then begin
    MessageDlg(Format('Ошибка при удалении книги %s: %s',
        [m_sAdmNo, m_couchDB.m_sResultString]), mtError, [mbOK], 0);
    Exit;
  end;
  BooksActionExecute(Self);
end;

function TMyCouchDBClientForm.GetBookCode(node: TTreeNode): string;
var
  jsDocument: TJSONObject;
begin
  Result := '';
  if node = nil then
    Exit;
  while True do begin
    if node.Parent = nil then begin
      if node.Data = nil then
        Exit;
      jsDocument := TBookTreeNodeData(node.Data).m_jsObject;
      if jsDocument = nil then
        Exit;
      Result := jsDocument.Values['code'].Value;
      Exit;
    end
    else
      node := node.Parent;
  end;
end;

procedure TMyCouchDBClientForm.ClearBookNode(node: TTreeNode; bWithYourself: Boolean);
var
  i: Integer;
begin
  if node = nil then
    Exit;
//  for i := 0 to node.Count - 1 do
  for i := node.Count - 1 downto 0 do
    ClearBookNode(node.Item[i], True);
  if bWithYourself then begin
    TBookTreeNodeData(node.Data).Free;
    node.Data := nil;
    node.Delete;
  end;
end;

function TMyCouchDBClientForm.LoadBookNode(node: TTreeNode): Boolean;
var
  jsResponse, jsRow, jsDoc: TJSONObject;
  jlRows, jlKey: TJSONArray;
  i: Integer;
  keyDocPairs: TKeyDocPairs;
  sOwnerID, sPrevOwnerID, sComplexKey: string;
  nSeqNo: Integer;
begin
  Result := False;
  if node = nil then
    Exit;
  if not m_couchDB.GetBookTree(m_sAdmNo) then begin
    MessageDlg(m_couchDB.m_sResultString, mtError, [mbOK], 0);
    Exit;
  end;
  jsResponse := TJSONObject.ParseJSONValue(m_couchDB.m_ssResponse.Text) as TJSONObject;
  if jsResponse = nil then
    Exit;
  jlRows := jsResponse.Values['rows'] as TJSONArray;
  keyDocPairs := TKeyDocPairs.Create;
  try
    if jlRows = nil then
      Exit;
    sPrevOwnerID := '';
    nSeqNo := 1;
    for i := 0 to jlRows.Count - 1 do begin
      jsRow := jlRows.Items[i] as TJSONObject;
      jlKey := jsRow.Values['key'] as TJSONArray;
      sOwnerID := jlKey.Items[0].Value;
      if sOwnerID <> sPrevOwnerID then begin
        sPrevOwnerID := sOwnerID;
        nSeqNo := 1;
      end;
      jsDoc := jsRow.Values['doc'] as TJSONObject;
      sComplexKey := Format('%s-%d', [sOwnerID, nSeqNo]);
      keyDocPairs.Add(TKeyDocPair.Create(sComplexKey, jsDoc));
       nSeqNo := nSeqNo + 1;
    end;
    keyDocPairs.Sort(CompareDocKeys);
    ClearBookNode(node, False);
    FillBookNode(node, keyDocPairs);
    Result := True;
  finally
    keyDocPairs.Free;
    jsResponse.Free;
  end;
end;

function TMyCouchDBClientForm.FillBookNode(node: TTreeNode; keyDocPairs: TKeyDocPairs): Boolean;
var
  sKey, sOwnerID, sDisplayName, sCode: string;
  nodeData, childNodeData: TBookTreeNodeData;
  nSeqNo, index: Integer;
  jsDoc: TJSONObject;
  keyDocPair: TKeyDocPair;
  childNode: TTreeNode;
begin
  Result := False;
  if (node = nil) or (node.Data = nil) or (keyDocPairs = nil) or (keyDocPairs.Count = 0) then
    Exit;
  nodeData := TBookTreeNodeData(node.Data);
  sOwnerID := nodeData.m_jsObject.Values['_id'].Value;
  nSeqNo := 1;
  while True do begin
    sKey := Format('%s-%d', [sOwnerID, nSeqNo]);
    index := keyDocPairs.GetIndexByKey(sKey);
    if index < 0 then
      System.Break;
    keyDocPair := keyDocPairs[index] as TKeyDocPair;
    sDisplayName := GetTreeNodeDisplayValue(keyDocPair.jsDoc);
    if sDisplayName = '' then begin
      sCode := keyDocPair.jsDoc.Values['code'].Value;
      sDisplayName := m_catalogue.GetNameByCode(sCode);
    end;
    jsDoc := CreateCopyJS(keyDocPair.jsDoc, '') as TJSONObject;
    childNodeData := TBookTreeNodeData.Create(jsDoc);
    childNode := tvBooks.Items.AddChildObject(node, sDisplayName, childNodeData);
    FillBookNode(childNode, keyDocPairs);
    nSeqNo := nSeqNo + 1;
  end;
  nodeData.m_bFilled := True;
  Result := True;
end;

procedure TMyCouchDBClientForm.FormMouseWheelDown(Sender: TObject;
  Shift: TShiftState; MousePos: TPoint; var Handled: Boolean);
begin
  if PtInRect(DmxActiveX1.ClientRect, DmxActiveX1.ScreenToClient(MousePos)) = TRUE then begin
    DmxActiveX1.Exec('Wheel', '-1');
    Handled := true;
  end;
end;

procedure TMyCouchDBClientForm.FormMouseWheelUp(Sender: TObject;
  Shift: TShiftState; MousePos: TPoint; var Handled: Boolean);
begin
  if PtInRect(DmxActiveX1.ClientRect, DmxActiveX1.ScreenToClient(MousePos)) = TRUE then begin
    DmxActiveX1.Exec('Wheel', '+1');
    Handled := true;
  end;
end;

function EncodeStrToHex(s: string): string;
var
  i: Integer;
begin
  Result := '';
  if s = '' then
    Exit;
  for i := 1 to Length(s) do
    Result := Result + Format('\''%.2x', [Byte(s[i])]);
end;

procedure TMyCouchDBClientForm.ClearGeoRefsInNodes(node: TTreeNode);
var
  i: Integer;
  nodeData: TBookTreeNodeData;
begin
  if node = nil then
    Exit;
  nodeData := TBookTreeNodeData(node.Data);
  if nodeData <> nil then
    SetLength(nodeData.m_aConnectedGeo, 0);
  for i := 0 to node.Count - 1 do
    ClearGeoRefsInNodes(node.Item[i]);
end;

procedure TMyCouchDBClientForm.udConnectedGeoClick(Sender: TObject;
  Button: TUDBtnType);
var
  node: TTreeNode;
  nodeData: TBookTreeNodeData;
  geoInfo: TGeoInfo;
  iCurGeoItemIndex, iCurGeo, i: Integer;
begin
  node := tvBooks.Selected;
  if node = nil then
    Exit;
  nodeData := TBookTreeNodeData(node.Data);
  if nodeData = nil then
    Exit;
  if Length(nodeData.m_aConnectedGeo) = 0 then
    Exit;
  iCurGeoItemIndex := lbxConnectedGeo.ItemIndex;
  iCurGeo := -1;
  if iCurGeoItemIndex >= 0 then
    for i := 0 to Length(nodeData.m_aConnectedGeo) - 1 do
      if nodeData.m_aConnectedGeo[i] = iCurGeoItemIndex then begin
        iCurGeo := i;
        System.Break;
      end;
  if iCurGeo >= 0 then begin
    if Button = btNext then begin
      if iCurGeo = Length(nodeData.m_aConnectedGeo) - 1 then
        Exit;
      iCurGeo := iCurGeo + 1;
    end
    else begin
      if iCurGeo = 0 then
        Exit;
      iCurGeo := iCurGeo - 1;
    end;
  end
  else
    iCurGeo := 0;
  lbxConnectedGeo.ItemIndex := nodeData.m_aConnectedGeo[iCurGeo];
  geoInfo := TGeoInfo(lbxConnectedGeo.Items.Objects[lbxConnectedGeo.ItemIndex]);
  for i := 0 to geoInfo.infoNodes.Count - 1 do
    if geoInfo.infoNodes[i] = node then begin
      geoInfo.nCurrentInfoNode := i;
      System.Break;
    end;
  UpdateInfoAndGeoCounters;
  lbxConnectedGeoClick(Self);
end;

procedure TMyCouchDBClientForm.UpdateInfoAndGeoCounters;
var
  geoInfo: TGeoInfo;
  infoNodeFromGeo: TTreeNode;
  nodeData: TBookTreeNodeData;
  i: Integer;
begin
  pnOneOfConnectedInfo.Caption := '';
  pnOneOfConnectedGeo.Caption := '';
  udConnectedInfo.Min := 0;
  udConnectedInfo.Max := 0;
  udConnectedInfo.Position := 0;
  udConnectedGeo.Min := 0;
  udConnectedGeo.Max := 0;
  udConnectedGeo.Position := 0;
  try
    if lbxConnectedGeo.ItemIndex < 0 then
      Exit;
    geoInfo := TGeoInfo(lbxConnectedGeo.Items.Objects[lbxConnectedGeo.ItemIndex]);
    if (geoInfo.nCurrentInfoNode < 0) or (geoInfo.nCurrentInfoNode >= geoInfo.infoNodes.Count) then
      Exit;
    pnOneOfConnectedInfo.Caption := Format('%d из %d', [geoInfo.nCurrentInfoNode + 1,
        geoInfo.infoNodes.Count]);
    udConnectedInfo.Min := 0;
    udConnectedInfo.Max := geoInfo.infoNodes.Count - 1;
    udConnectedInfo.Position := geoInfo.nCurrentInfoNode;
    infoNodeFromGeo := TTreeNode(geoInfo.infoNodes[geoInfo.nCurrentInfoNode]);
    nodeData := TBookTreeNodeData(infoNodeFromGeo.Data);
    for i := 0 to Length(nodeData.m_aConnectedGeo) - 1 do
      if nodeData.m_aConnectedGeo[i] = lbxConnectedGeo.ItemIndex then begin
        pnOneOfConnectedGeo.Caption := Format('%d из %d', [i + 1,
            Length(nodeData.m_aConnectedGeo)]);
        udConnectedGeo.Min := 0;
        udConnectedGeo.Max := Length(nodeData.m_aConnectedGeo) - 1;
        udConnectedGeo.Position := i;
        Exit;
      end;
  finally
    udConnectedInfo.Invalidate;
    udConnectedGeo.Invalidate;
  end;
end;

procedure ExportAttributesToXML(jbAttributes: TJSONValue; parentXMLNode: IXMLNode);
var
  sAttrName: string;
  jbField: TJSONValue;
  jlField: TJSONArray;
  i, j, code, nAttributes: Integer;
  sValue: string;
  xmlAttrNode: IXMLNode;
begin
  if (jbAttributes = nil) or (parentXMLNode = nil) then
    Exit;
  if jbAttributes is TJSONObject then
    nAttributes := (jbAttributes as TJSONObject).Count
  else if jbAttributes is TJSONArray then
    nAttributes := (jbAttributes as TJSONArray).Count
  else
    Exit;
  for i := 0 to nAttributes - 1 do begin
    if jbAttributes is TJSONObject then begin
      sAttrName := (jbAttributes as TJSONObject).Pairs[i].JsonString.Value;
      xmlAttrNode := parentXMLNode.AddChild(sAttrName);
      jbField := (jbAttributes as TJSONObject).Pairs[i].JsonValue;
    end
    else begin
      xmlAttrNode := parentXMLNode.AddChild('Item');
      jbField := (jbAttributes as TJSONArray).Items[i];
    end;
    if (jbField is TJSONObject) or (jbField is TJSONArray) then
      ExportAttributesToXML(jbField, xmlAttrNode)
    else if jbField is TJSONString then begin
      sValue := StringReplace(jbField.Value, #$A, '\n', [rfReplaceAll]);
      for j := 1 to Length(sValue) do
        if Ord(sValue[j]) < 32 then
          sValue[j] := '?';
      xmlAttrNode.Text := sValue;
    end
    else
      xmlAttrNode.Text := jbField.Value;
  end;
end;

procedure ExportNodeToXML(node: TTreeNode; parentXMLNode: IXMLNode);
var
  nodeData: TBookTreeNodeData;
  xmlNode, xmlAttrNode, xmlAttrsNode, xmlAssocNode: IXMLNode;
  jsAttributes: TJSONObject;
  jlAssociations: TJSONArray;
  sAttrName: string;
  jbField: TJSONValue;
  i: Integer;
  sValue, sID: string;
begin
  if (node = nil) or (parentXMLNode = nil) then
    Exit;
  nodeData := TBookTreeNodeData(node.Data);
  if (nodeData = nil) or (nodeData.m_jsObject = nil) then
    Exit;
  sID := nodeData.m_jsObject.Values['_id'].Value;
  xmlNode := parentXMLNode.AddChild('BookObject');
  xmlNode.Attributes['_id'] := sID;
  xmlNode.Attributes['_rev'] := nodeData.m_jsObject.Values['_rev'].Value;
  xmlNode.Attributes['code'] := nodeData.m_jsObject.Values['code'].Value;
  if Assigned(nodeData.m_jsObject.Values['my_owner']) then
    xmlNode.Attributes['my_owner'] := nodeData.m_jsObject.Values['my_owner'].Value;
  if Assigned(nodeData.m_jsObject.Values['my_seqNumber']) then
    xmlNode.Attributes['my_seqNumber'] := nodeData.m_jsObject.Values['my_seqNumber'].Value;
  jsAttributes := nodeData.m_jsObject.Values['attributes'] as TJSONObject;
  if jsAttributes <> nil then begin
    xmlAttrsNode := xmlNode.AddChild('attributes');
    ExportAttributesToXML(jsAttributes, xmlAttrsNode);
  end;
  jlAssociations := nodeData.m_jsObject.Values['featureAssociations'] as TJSONArray;
  if jlAssociations <> nil then begin
    xmlAssocNode := xmlNode.AddChild('featureAssociations');
    ExportAttributesToXML(jlAssociations, xmlAssocNode);
  end;
  for i := 0 to node.Count - 1 do
    ExportNodeToXML(node.Item[i], xmlNode);
end;

procedure TMyCouchDBClientForm.ExportToXMLActionExecute(Sender: TObject);
var
  node: TTreeNode;
  nodeData: TBookTreeNodeData;
  xmlNode: IXMLNode;
  sFileName, sExt: string;
begin
  node := tvBooks.Selected;
  if node = nil then
    Exit;
  SaveDialog1.Filter := 'XML-файлы (*.xml)|*.xml';
  SaveDialog1.Title := 'Задайте расположение и имя XML-файла';
  if not SaveDialog1.Execute then
    Exit;
  sExt := ExtractFileExt(SaveDialog1.FileName);
  if sExt <> '' then
    sFileName := ExtractFilePath(SaveDialog1.FileName) + ExtractFileName(SaveDialog1.FileName)
  else
    sFileName := ExtractFilePath(SaveDialog1.FileName) + ExtractFileName(SaveDialog1.FileName) + '.xml';
  if FileExists(sFileName) then begin
    if MessageDlg(Format('Файл %s существует. Заменить его?', [sFileName]),
        mtConfirmation, [mbYes, mbNo], 0) = mrNo then
      Exit;
  end;
  XMLDocument1.ChildNodes.Clear;
  xmlNode := XMLDocument1.CreateElement('Book', '');
  xmlNode.Attributes['AdmNo'] := m_sAdmNo;
  XMLDocument1.DocumentElement := xmlNode;
  nodeData := TBookTreeNodeData(node.Data);
  if (node.Parent = nil) and not nodeData.m_bFilled and not LoadBookNode(node) then
    Exit;
  node.Expand(True);
  ExportNodeToXML(node, XMLDocument1.DocumentElement);
  node.Collapse(True);
  XMLDocument1.SaveToFile(sFileName);
  MessageDlg(Format('Фрагмент книги %s успешно экспортирован в файл %s',
      [m_sAdmNo, sFileName]), mtInformation, [mbOK], 0);
end;

procedure TMyCouchDBClientForm.ExportToGeoJSONActionExecute(
  Sender: TObject);
var
  sAdmNo, sContent: string;
  jsFeatureCollection: TJSONObject;
  i: Integer;
  ss: TStringStream;
  fs: TFileStream;
  sFileName, sExt, sError: string;
begin
  sAdmNo := GetAdmNo;
  if sAdmNo = '' then begin
    MessageDlg('Не удалось определить адмиралтейский номер текущего пособия', mtError, [mbOK], 0);
    Exit;
  end;
  SaveDialog1.Filter := 'GeoJSON-файлы (*.geojson)|*.geojson';
  SaveDialog1.Title := 'Задайте расположение и имя GeoJSON-файла';
  if not SaveDialog1.Execute then
    Exit;
  sExt := ExtractFileExt(SaveDialog1.FileName);
  if sExt <> '' then
    sFileName := ExtractFilePath(SaveDialog1.FileName) + ExtractFileName(SaveDialog1.FileName)
  else
    sFileName := ExtractFilePath(SaveDialog1.FileName) + ExtractFileName(SaveDialog1.FileName) + '.geojson';
  if FileExists(sFileName) then begin
    if MessageDlg(Format('Файл %s существует. Заменить его?', [sFileName]),
        mtConfirmation, [mbYes, mbNo], 0) = mrNo then
      Exit;
  end;
  jsFeatureCollection := TJSONObject.Create;
  if not m_couchDB.GetBookFeatureCollection(sAdmNo, jsFeatureCollection, sError) then begin
    MessageDlg(sError, mtError, [mbOK], 0);
    Exit;
  end;
  i := 0;
  sContent := jsFeatureCollection.ToJSON;
  ss := TStringStream.Create(sContent);
  fs := TFileStream.Create(sFileName, fmCreate);
  fs.CopyFrom(ss, ss.Size);
  fs.Free;
  ss.Free;
  jsFeatureCollection.Free;
  MessageDlg(Format('Экспорт геообъектов книги %s успешно в файл %s успешно выполнен',
      [sAdmNo, sFileName]), mtInformation, [mbOK], 0);
end;

procedure TMyCouchDBClientForm.richDocumentKeyPress(Sender: TObject;
  var Key: Char);
begin
  lbxConnectedGeoKeyPress(Sender, Key);
end;

procedure TMyCouchDBClientForm.lbxConnectedGeoKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
var
  geoInfo: TGeoInfo;
  relOffset, top, dir, typ: Integer;
  pcGuid, pcAcronym, pcName: TShortStr;
begin
  if lbxConnectedGeo.ItemIndex < 0 then
    Exit;
  if (Key <> Ord('I')) or not (ssAlt in Shift) then
    Exit;
  geoInfo := TGeoInfo(lbxConnectedGeo.Items.Objects[lbxConnectedGeo.ItemIndex]);
  if geoInfo = nil then
    Exit;
  dm_Open(PAnsiChar(AnsiString(m_sMapFile)), False);
  relOffset := dm_frst_relation(geoInfo.nOffset, top);
  dm_Done;
  if relOffset > 0 then
    DmxActiveX1.dlg_info(m_sMapFile, relOffset);
end;

procedure TMyCouchDBClientForm.richDocumentKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  lbxConnectedGeoKeyDown(Sender, Key, Shift);
end;

function TMyCouchDBClientForm.IsConditionMet(jsDocument, jsDisplay: TJSONObject): Boolean;
var
  sCondition, sOperand1, sOperand2, sValue: string;
  ssOperands: TStrings;
  nOperands: Integer;
begin
  Result := False;
  if (jsDocument = nil) or (jsDisplay = nil) then
    Exit;
  if jsDisplay.Values['condition'] = nil then begin
    Result := True;
    Exit;
  end;
  sCondition := Trim(jsDisplay.Values['condition'].Value);
  ssOperands := TStringList.Create;
  nOperands := ExtractStrings(['='], [], PWideChar(sCondition), ssOperands);
  if nOperands <> 2 then
    Exit;
  sOperand1 := Trim(ssOperands[0]);
  sOperand2 := Trim(ssOperands[1]);
  Result := sOperand2 = GetAttrValue(jsDocument, sOperand1, '', False);
end;

procedure TMyCouchDBClientForm.chbxSatelliteOnClick(Sender: TObject);
begin
  if chbxSatelliteOn.Checked then begin
    DmxActiveX1.Exec('#sasCache', m_sCacheDir);
    DmxActiveX1.Exec('#sasChart', m_sSasChart)
  end
  else
    DmxActiveX1.Exec('#sasChart', '')
end;

procedure TMyCouchDBClientForm.SelectCacheFolderActionExecute(
  Sender: TObject);
begin
  SelectCacheFolderForm := TSelectCacheFolderForm.Create(Self, m_sCacheDir);
  if SelectCacheFolderForm.ShowModal = mrOK then
    m_sCacheDir := SelectCacheFolderForm.m_sCacheFolder;
  SelectCacheFolderForm.Release;
  EnablingActions(True);
end;

{
procedure TMyCouchDBClientForm.ShowAlphaActionExecute(Sender: TObject);
var
  jlObjects: TJSONArray;
  jsObject, jsAttributes: TJSONObject;
  i: Integer;
begin
  jlObjects := TJSONArray.Create;
  try
    if not m_couchDB.GetAlphaObjects(m_sAdmNo, jlObjects) then begin
      MessageDlg(Format('Ошибка при получении алфавитного указателя пособия %s: %s',
          [m_sAdmNo, m_couchDB.m_sResultString]), mtError, [mbOK], 0);
      Exit;
    end;
    lbxAlpha.Clear;
    for i := 0 to jlObjects.Count - 1 do begin
      jsAttributes := (jlObjects.Items[i] as TJSONObject).Values['attributes'] as TJSONObject;
      lbxAlpha.AddItem(Format('%s %s', [jsAttributes.Values['name_rus'].Value,
          jsAttributes.Values['txNomTerm'].Value]), nil);
    end;
  finally
    jlObjects.Free;
  end;
end;
}

procedure TMyCouchDBClientForm.lbxConnectedGeoDrawItem(
  Control: TWinControl; Index: Integer; Rect: TRect;
  State: TOwnerDrawState);
var
  geoInfo: TGeoInfo;
begin
  with lbxConnectedGeo.Canvas do
  begin
    FillRect(Rect);
    geoInfo := lbxConnectedGeo.Items.Objects[Index] as TGeoInfo;
    if geoInfo.nOffset > 0 then
      Font.Style := [fsBold];
    TextOut(Rect.Left + 1, Rect.Top + 1, lbxConnectedGeo.Items[Index]);
  end;
end;

procedure TMyCouchDBClientForm.ShowBookInBrowserActionExecute(
  Sender: TObject);
var
  node: TTreeNode;
  nodeData: TBookTreeNodeData;
  sHTMLContent, sHeader, sHTMLFile: string;
  //sUTF8: UTF8String;
  sUTF8: AnsiString;
  fHTML: TextFile;
  htmlDoc2: IHTMLDocument2;
  ss: TStringStream;
begin
  node := tvBooks.Selected;
  if (node = nil) or (node.Data = nil) then
    Exit;
  nodeData := TBookTreeNodeData(node.Data);
  if (node.Parent = nil) and not nodeData.m_bFilled and not LoadBookNode(node) then
    Exit;
  m_sHighlightedID := '';
  node.Expand(True);
  nodeData.m_bFilled := True;
  m_bWasTableRow := False;
  m_bIsParentTableRow := False;
  sHTMLContent := '';
  m_BookNodes.Clear;
//  ExportNestedDocumentsToHTML(node, sHTMLContent);
  ss := TStringStream.Create('');
  ExportNestedDocumentsToHTML(node, ss);
  sHTMLContent := ss.DataString;
  ss.Free;
  m_BookNodes.Sort(CompareBookNodes);
  if m_bWasTableRow then
    sHTMLContent := sHTMLContent + '</table>';
  sHTMLContent := Format('<body>%s</body>', [sHTMLContent]);
  sHeader := Format('<head><meta charset="utf-8"><title>%s</title>' +
      '<link href="styles/style.css" rel="stylesheet" type="text/css"></head>', [m_sAdmNo]);
  sHTMLContent := Format('<!DOCTYPE html><html>%s%s</html>', [sHeader, sHTMLContent]);
  //sUTF8 := MyUTF8Encode('АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ');
  sUTF8 := MyUTF8Encode(sHTMLContent);
  //sUTF8 := AnsiToUtf8(sHTMLContent);
//  sHTMLFile := ExtractFilePath(Application.ExeName) + 'book.html';
  sHTMLFile := GetAppDataFolder + 'MyCouchDBClient\book.html';
  AssignFile(fHTML, sHTMLFile);
  Rewrite(fHTML);
  //WriteLn(fHTML, sHTMLContent);
  WriteLn(fHTML, sUTF8);
  CloseFile(fHTML);
  wbBook.Navigate(sHTMLFile);
  repeat
    Application.ProcessMessages;
  until wbBook.ReadyState >= READYSTATE_COMPLETE;
  htmlDoc2 := wbBook.Document as IHTMLDocument2;
  m_EventHandler := THTMLEvent.Create(htmlDoc2);
  m_EventHandler.OnEvent := OnHTMLEvent;
  htmlDoc2.onclick := m_EventHandler as IDispatch;
  htmlDoc2.onkeypress := m_EventHandler as IDispatch;
  htmlDoc2.onkeydown := m_EventHandler as IDispatch;
  node.Collapse(True);
  m_ParentDisplayedNode := node;
  m_bBookHTMLReady := True;
  EnablingActions(True);
  tvBooks.SetFocus;
end;

{
procedure TMyCouchDBClientForm.ExportNestedDocumentsToHTML(node: TTreeNode;
    var sHTMLContent: string);
var
  i: Integer;
  sParentCode, sParentDocType: string;
begin
  if node = nil then
    Exit;
  if node.Data = nil then
    Exit;
  if (node.Parent <> nil) and (node.Parent.Data <> nil) then begin
    sParentCode := TBookTreeNodeData(node.Parent.Data).m_jsObject.Values['code'].Value;
    sParentDocType := GetDocType(sParentCode);
    if sParentDocType = 'tableRow' then
      Exit;
  end;
  ExportDocumentToHTML(node, sHTMLContent, '');
  m_BookNodes.AddObject(TBookTreeNodeData(node.Data).m_jsObject.Values['_id'].Value, node);
  for i := 0 to node.Count - 1 do
    ExportNestedDocumentsToHTML(node.Item[i], sHTMLContent);
end;
}

procedure TMyCouchDBClientForm.ExportNestedDocumentsToHTML(node: TTreeNode;
    ssHTMLContent: TStringStream);
var
  i: Integer;
  sParentCode, sParentDocType, sHTMLContent: string;
begin
  if node = nil then
    Exit;
  if node.Data = nil then
    Exit;
  if (node.Parent <> nil) and (node.Parent.Data <> nil) then begin
    sParentCode := TBookTreeNodeData(node.Parent.Data).m_jsObject.Values['code'].Value;
    sParentDocType := GetDocType(sParentCode);
    if sParentDocType = 'tableRow' then
      Exit;
  end;
  sHTMLContent := '';
  ExportDocumentToHTML(node, sHTMLContent, '');
  ssHTMLContent.WriteString(sHTMLContent);
  m_BookNodes.Add(node);
  for i := 0 to node.Count - 1 do
    ExportNestedDocumentsToHTML(node.Item[i], ssHTMLContent);
end;

function SplitIntoParagraphs(sLine: string; paragraphs: TStrings): Boolean;
var
  iPos1, iPos2: Integer;
  sPar: string;
begin
  Result := False;
  if (sLine = '') or (paragraphs = nil) then
    Exit;
  paragraphs.Clear;
  iPos1 := 1;
  while True do begin
    iPos2 := PosEx(#10, sLine, iPos1);
    if iPos2 > 0 then
      sPar := Trim(MidStr(sLine, iPos1, iPos2 - iPos1))
    else
      sPar := Trim(MidStr(sLine, iPos1, Length(sLine)));
    if sPar <> '' then
      paragraphs.Add(sPar)
    else
      paragraphs.Add('<br>');
    if iPos2 = 0 then
      System.Break;
    if iPos2 = Length(sLine) then begin
      paragraphs.Add('<br>');
      System.Break;
    end;
    iPos1 := iPos2 + 1;
  end;
  Result := True;
end;

function ProcessStyleTags(sValue, sClass, sFieldWidth, sID: string): string;
var
  iPos, iOpenPos, iClosePos, iBoldFirstPos, iBoldLastPos, nOpen, nClose, iTagType, i: Integer;
  bCentered, bFirst, bWrong: Boolean;
  sOpenTag, sCloseTag, sAttributes: string;
  paragraphs: TStringList;
begin
  Result := '';
  if sValue = '' then
    Exit;
  bCentered := False;
  sValue := AnsiReplaceStr(sValue, '\c-', '');
  iOpenPos := PosEx('\c', sValue, 1);
  if iOpenPos > 0 then begin
    bCentered := True;
    sValue := AnsiReplaceStr(sValue, '\c', '');
  end;
  for iTagType := 0 to 2 do begin
    sOpenTag := tags[iTagType];
    sCloseTag := tags[iTagType] + '-';
    nOpen := 0;
    nClose := 0;
    iPos := 1;
    while True do begin
      iOpenPos := PosEx(sOpenTag, sValue, iPos);
      iClosePos := PosEx(sCloseTag, sValue, iPos);
      if iOpenPos > 0 then
        if iClosePos = iOpenPos then begin
          nClose := nClose + 1;
          iPos := iClosePos + 3
        end
        else begin
          nOpen := nOpen + 1;
          iPos := iOpenPos + 3
        end
      else
        System.Break;
    end;
    if nClose > nOpen then begin
      sValue := AnsiReplaceStr(sValue, sCloseTag, '');
      sValue := AnsiReplaceStr(sValue, sOpenTag, '');
    end
    else
      for i := 0 to nOpen - nClose - 1 do
        sValue := sValue + sCloseTag;
    case iTagType of
      0: begin
        sValue := AnsiReplaceStr(sValue, '\b-', '</b>');
        sValue := AnsiReplaceStr(sValue, '\b', '<b>');
      end;
      1: begin
        sValue := AnsiReplaceStr(sValue, '\i-', '</i>');
        sValue := AnsiReplaceStr(sValue, '\i', '<i>');
      end;
      2: begin
        sValue := AnsiReplaceStr(sValue, '\e-', '</span>');
        sValue := AnsiReplaceStr(sValue, '\e', '<span class="spaced">');
      end;
    end;
  end;
  paragraphs := TStringList.Create;
  SplitIntoParagraphs(sValue, paragraphs);
  sValue := '';
  for i := 0 to paragraphs.Count - 1 do begin
    sAttributes := '';
    if sClass <> '' then
      sAttributes := Format(' class="%s"', [sClass]);
    if sFieldWidth <> '' then
      sAttributes := sAttributes + Format(' width="%s"', [sFieldWidth]);
    if sID <> '' then
      sAttributes := sAttributes + Format(' id="%s"', [sID]);
    sValue := sValue + Format('<p%s>%s</p>', [sAttributes, paragraphs[i]]);
  end;
  paragraphs.Free;
  if bCentered then
    sValue := Format('<div class="centered">%s</div>', [sValue]);
  Result := sValue;
end;

procedure TMyCouchDBClientForm.ExportDocumentToHTML(node: TTreeNode;
    var sHTMLContent: string; sFieldWidth: string);
var
  jsDocument, jsDocs, jsDocDescr, jsDisplay, jsChildDoc, jsPreviousDoc,
      jsParentDoc, jsAttributes: TJSONObject;
  jlDisplay, jlHeaders, jlHeaderRow, jlValues: TJSONArray;
  sCode, sContext, sAttrCode, sDateTimeFormat, sValue, sStyle, sClass, sItemValue,
      sColummns, sID, sChildID, sPictureName, sExeFolder, sPictureFile: string;
  index, i, fieldWidth, iHeader, iPos1, iPos2, maxFieldSize: Integer;
  textSettings: TMyTextSettings;
  bFirstRow, bFreeHeaders: Boolean;
  ssColumns: TStringList;
  fs: TFileStream;
  bPictureIsPresent: Boolean;
begin
  if node = nil then
    Exit;
  if node.Data = nil then
    Exit;
  jsDocument := TBookTreeNodeData(node.Data).m_jsObject;
  if (jsDocument = nil) or (jsDocument.Values['code'] = nil) then
    Exit;
  sCode := jsDocument.Values['code'].Value;
  bPictureIsPresent := False;
  if sCode = 'I_Illus' then begin
    sPictureName := GetPictureName(jsDocument);
    if sPictureName <> '' then begin
      sPictureFile := GetAppDataFolder + 'MyCouchDBClient\images\' + sPictureName;
      if not FileExists(sPictureFile) then begin
        fs := TFileStream.Create(sPictureFile, fmCreate);
        sPictureName := LoadPicture(jsDocument, fs);
        fs.Free;
      end;
      if sPictureName <> '' then begin
        sHTMLContent := sHTMLContent + Format('<img class="ST_Illus" src="images/%s">', [sPictureName]);
        bPictureIsPresent := True;
      end;
    end;
  end;
  if not Assigned(m_jsDocStyles) then
    Exit;
  jsDocs := m_jsDocStyles.Values['docs'] as TJSONObject;
  if jsDocs = nil then
    Exit;
  jsDocDescr := jsDocs.Values[sCode] as TJSONObject;
  if jsDocDescr = nil then
    Exit;
  jlDisplay := jsDocDescr.Values['display'] as TJSONArray;
  if jlDisplay = nil then
    Exit;
  sID := jsDocument.Values['_id'].Value;
  sContext := GetDocContext(node);
  if GetDisplayIndexByContext(jsDocument, sContext) < 0 then
    sContext := '';
  textSettings := nil;
  bFreeHeaders := False;
  if (jsDocDescr.Values['type'] <> nil) and (jsDocDescr.Values['type'].Value = 'tableRow') then begin
    if not m_bWasTableRow then
      sHTMLContent := sHTMLContent + '<table>';
    m_bWasTableRow := True;
  end
  else if not m_bIsParentTableRow then begin
    if m_bWasTableRow then
      sHTMLContent := sHTMLContent + '</table>';
      m_bWasTableRow := False;
  end;
  try
    for index := 0 to jlDisplay.Count - 1 do begin
      jsDisplay := jlDisplay.Items[index] as TJSONObject;
      if not(((sContext = '') and (jsDisplay.Values['context'] = nil)) or
          ((sContext <> '') and (jsDisplay.Values['context'] <> nil) and
          DoesSubContextMatch(jsDisplay.Values['context'].Value, sContext))) or
          not IsConditionMet(jsDocument, jsDisplay) then
        Continue;
      if (sCode = 'I_Illus') and (index = 0) and bPictureIsPresent then
        Continue;
      sStyle := '';
      if jsDisplay.Values['style'] <> nil then
        sStyle := jsDisplay.Values['style'].Value;
      if sStyle <> '' then
        sClass := sStyle
      else
        sClass := sCode;
      sValue := '';
      if (jsDocDescr.Values['type'] <> nil) and (jsDocDescr.Values['type'].Value = 'tableRow') then begin
        m_bWasTableRow := True;
        textSettings := TMyTextSettings.Create;
        GetTextSettings(jsDocument, index, sContext, textSettings);
        if node.Index = 0 then
          bFirstRow := True
        else begin
          jsPreviousDoc := TBookTreeNodeData(node.Parent.Item[node.Index - 1].Data).m_jsObject;
          bFirstRow := jsPreviousDoc.Values['code'].Value <> sCode;
        end;
        jlHeaders := nil;
        if jsDisplay.Values['columnsAttr'] <> nil then begin
          jsParentDoc := TBookTreeNodeData(node.Parent.Data).m_jsObject;
          jsAttributes := jsParentDoc.Values['attributes'] as TJSONObject;
          if jsAttributes.Values[jsDisplay.Values['columnsAttr'].Value] <> nil then begin
            sColummns := jsAttributes.Values[jsDisplay.Values['columnsAttr'].Value].Value;
            if sColummns <> '' then begin
              ssColumns := TStringList.Create;
              iPos1 := 1;
              while True do begin
                iPos2 := PosEx(';', sColummns, iPos1);
                if iPos2 > 0 then begin
                  ssColumns.Add(MidStr(sColummns, iPos1, iPos2 - iPos1));
                  iPos1 := iPos2 + 1;
                end
                else begin
                  ssColumns.Add(MidStr(sColummns, iPos1, Length(sColummns)));
                  System.Break;
                end;
              end;
              if bFirstRow then begin
                jlHeaders := TJSONArray.Create;
                jlHeaderRow := TJSONArray.Create;
                for i := 0 to ssColumns.Count - 1 do
                  jlHeaderRow.Add(ssColumns[i]);
                iHeader := 0;
                jlHeaders.Add(jlHeaderRow);
                bFreeHeaders := True;
              end;
              SetLength(textSettings.tabs, ssColumns.Count - 1);
//              maxFieldSize := (Round(richDocument.ClientWidth / Screen.PixelsPerInch * 72) -
//                  textSettings.rightIndent - textSettings.firstIndent) div ssColumns.Count;
              maxFieldSize := (Round(wbBook.ClientWidth / Screen.PixelsPerInch * 72) -
                  textSettings.rightIndent - textSettings.firstIndent) div ssColumns.Count;
              for i := 0 to ssColumns.Count - 2 do
                textSettings.tabs[i] := textSettings.firstIndent + (i + 1) * maxFieldSize;
            end;
          end;
        end
        else if bFirstRow then
          jlHeaders := jsDisplay.Values['headers'] as TJSONArray;
        if jlHeaders <> nil then
          for iHeader := 0 to jlHeaders.Count - 1 do begin
            jlHeaderRow := jlHeaders.Items[iHeader] as TJSONArray;
            for i := 0 to jlHeaderRow.Count - 1 do begin
              sFieldWidth := '';
              if i < jlHeaderRow.Count - 1 then begin
                if i = 0 then
                  fieldWidth := textSettings.tabs[i]
                else
                  fieldWidth := textSettings.tabs[i] - textSettings.tabs[i - 1];
                sFieldWidth := Format('; width: %dpt', [fieldWidth]);
              end;
              sItemValue := jlHeaderRow.Items[i].Value;
              sItemValue := ProcessStyleTags(sItemValue, 'ST_FieldCenterBold', '', '');
              sValue := sValue + Format('<td style="vertical-align: top; padding-right: 10pt%s; font-weight: bold">%s</td>',
                  [sFieldWidth, sItemValue]);
            end;
            sValue := Format('<tr>%s</tr>', [sValue]);
            sHTMLContent := sHTMLContent + sValue;
            sValue := '';
          end;
        jlValues := jsDisplay.Values['values'] as TJSONArray;
        if (jlValues <> nil) then
          for i := 0 to jlValues.Count - 1 do begin
            sFieldWidth := '';
            if i < jlValues.Count - 1 then begin
              if i = 0 then
                fieldWidth := textSettings.tabs[i]
              else
                fieldWidth := textSettings.tabs[i] - textSettings.tabs[i - 1];
              sFieldWidth := Format('; width: %dpt', [fieldWidth]);
            end;
            sItemValue := GetDisplayValue(jsDocument, jlValues.Items[i].Value, '');
            sItemValue := ProcessStyleTags(sItemValue, 'ST_FieldCenter', '', '');
            sValue := sValue + Format('<td style="vertical-align: top; padding-right: 10pt%s">%s</td>',
                [sFieldWidth, sItemValue]);
          end
        else begin
          m_bIsParentTableRow := True;
          for i := 0 to node.Count - 1 do begin
            if node.Item[i].Data = nil then
              Exit;
            jsChildDoc := TBookTreeNodeData(node.Item[i].Data).m_jsObject;
            if GetDocType(jsChildDoc) <> 'tableRow' then begin
              sFieldWidth := '';
              if i < node.Count - 1 then begin
                if i = 0 then
                  fieldWidth := textSettings.tabs[i]
                else
                  fieldWidth := textSettings.tabs[i] - textSettings.tabs[i - 1];
                sFieldWidth := Format('; width: %dpt', [fieldWidth]);
              end;
              sItemValue := '';
              ExportDocumentToHTML(node.Item[i], sItemValue, '');
              sValue := sValue + Format('<td style="vertical-align: top; padding-right: 10pt%s">%s</td>',
                  [sFieldWidth, sItemValue]);
            end;
          end;
          m_bIsParentTableRow := False;
        end;
        sValue := Format('<tr id="%s">%s</tr>', [sID, sValue]);
        textSettings.Free;
      end
      else begin
        if jsDisplay.Values['attribute'] = nil then
          Continue;
        sAttrCode := jsDisplay.Values['attribute'].Value;
        if (jsDisplay.Values['where'] = nil) or (jsDisplay.Values['where'].Value = 'everywhere') then begin
          sDateTimeFormat := '';
          if jsDisplay.Values['dateTimeFormat'] <> nil then
            sDateTimeFormat := jsDisplay.Values['dateTimeFormat'].Value;
          sValue := GetDisplayValue(jsDocument, sAttrCode, sDateTimeFormat);
        end;
        sValue := ProcessStyleTags(sValue, sClass, sFieldWidth, sID);
      end;
      sHTMLContent := sHTMLContent + sValue;
    end;
  finally
    if bFreeHeaders then
      jlHeaders.Free;
  end;
end;

procedure TMyCouchDBClientForm.OnHTMLEvent(EventObject: IHTMLEventObj; EventType: string);
var
  htmlElement: IHTMLElement;
  sID: string;
  node: TTreeNode;
  index: Integer;
  chKey: Char;
  key: Word;
begin
//  MessageDlg(Format('Сработало событие %s', [EventType]), mtInformation, [mbOK], 0);
  if EventType = 'keypress' then begin
    chKey := Chr(EventObject.keyCode);
    if chKey = 'i' then
        lbxConnectedGeoKeyPress(Self, chKey);
  end
  else if EventType = 'keydown' then begin
    chKey := Chr(EventObject.keyCode);
    if chKey = 'i' then
      if EventObject.altKey = BOOL(True) then begin
        key := EventObject.keyCode;
        lbxConnectedGeoKeyDown(Self, key, [ssAlt]);
      end;
  end
  else if EventType = 'click' then begin
    sID := '';
    htmlElement := EventObject.srcElement;
    if Assigned(htmlElement) then
      while (AnsiCompareText(htmlElement.tagName, 'b') = 0) or
          (AnsiCompareText(htmlElement.tagName, 'i') = 0) or
          (AnsiCompareText(htmlElement.tagName, 'span') = 0) do
        htmlElement := htmlElement.parentElement;
      if AnsiCompareText(htmlElement.tagName, 'p') = 0 then
        if Assigned(htmlElement.parentElement) and
            (AnsiCompareText(htmlElement.parentElement.tagName, 'td') = 0) then
          sID := htmlElement.parentElement.parentElement.id
        else
          sID := htmlElement.id;
    if sID <> '' then begin
      index := m_BookNodes.GetIndexByKey(sID);
      if index >= 0 then begin
        node := m_BookNodes[index] as TTreeNode;
        if Assigned(node) then begin
          m_bScrollToHighlight := False;
          tvBooks.Selected := node;
          m_bScrollToHighlight := True;
        end;
      end;
    end;
  end;
end;

// Функция копирования каталога
function CopyDir(const fromDir, toDir: string) : Boolean;
var
   fos: TSHFileOpStruct;
begin
   ZeroMemory(@fos, SizeOf(fos));
   with fos do begin
     wFunc := FO_COPY;
     fFlags := FOF_ALLOWUNDO;
     pFrom := PChar(fromDir + #0);
     pTo := PChar(toDir)
   end;
   Result := (0 = ShFileOperation(fos));
end;

function TMyCouchDBClientForm.SelectExportFile(exportType: TExportType;
    defaultFileName: string): string;
var
  sFileName, sExt, sDefaultExt: string;
begin
  Result := '';
  case exportType of
    etHTML: begin
      SaveDialog1.Filter := 'HTML-файлы (*.html;*.htm)|*.html;*.htm';
      SaveDialog1.Title := 'Задайте расположение и имя HTML-файла';
      sDefaultExt := '.html';
    end;
    etDOC: begin
      SaveDialog1.Filter := 'Word-файлы (*.docx)|*.docx';
      SaveDialog1.Title := 'Задайте расположение и имя Word-файла';
      sDefaultExt := '.docx';
    end;
    etPDF: begin
      SaveDialog1.Filter := 'PDF-файлы (*.pdf)|*.pdf';
      SaveDialog1.Title := 'Задайте расположение и имя PDF-файла';
      sDefaultExt := '.pdf';
    end;
  end;
  SaveDialog1.FileName := defaultFileName + sDefaultExt;
  if not SaveDialog1.Execute then
    Exit;
  sExt := ExtractFileExt(SaveDialog1.FileName);
  if sExt <> '' then
    sFileName := ExtractFilePath(SaveDialog1.FileName) + ExtractFileName(SaveDialog1.FileName)
  else
    sFileName := ExtractFilePath(SaveDialog1.FileName) + ExtractFileName(SaveDialog1.FileName) + sDefaultExt;
  if FileExists(sFileName) then begin
    if MessageDlg(Format('Файл %s существует. Заменить его?', [sFileName]),
        mtConfirmation, [mbYes, mbNo], 0) = mrNo then
      Exit;
  end;
  Result := sFileName;
end;

function CopyHTMLFiles(htmlFileName: string): Boolean;
const IMAGE_REF_MARKER = '<img class="ST_Illus" src="images/';
var
  sImagesDir, sHTML, sImageFileName, sStylesDir, sStylesFile: string;
  fs: TFileStream;
  size, nImageRefPos, nImageFileNamePos, nDoubleQuotesPos: Integer;
  buffer: array of Char;
begin
  Result := False;
  if htmlFileName = '' then Exit;

  // Копируем файл book.html в файл с новым именем в целевую папку
  CopyFile(PChar(GetAppDataFolder + 'MyCouchDBClient\book.html'), PChar(htmlFileName), FALSE);

  // Копируем необходимые изображения
  sImagesDir := ExtractFilePath(htmlFileName) + 'images';
  if not DirectoryExists(sImagesDir) then
    CreateDir(sImagesDir);
  fs := TFileStream.Create(htmlFileName, fmOpenRead	or fmShareDenyWrite);
  size := fs.Seek(0, soFromEnd);
  SetLength(buffer, size + 1);
  fs.Seek(0, soFromBeginning);
  fs.Read(buffer[0], size);
  buffer[size] := #0;
  fs.Free;
  sHTML := UTF8Decode(PChar(buffer));
  nImageRefPos := 1;
  while True do begin
    nImageRefPos := PosEx(IMAGE_REF_MARKER, sHTML, nImageRefPos);
    if nImageRefPos = 0 then
      System.Break;
    nImageFileNamePos := nImageRefPos + Length(IMAGE_REF_MARKER);
    nDoubleQuotesPos := PosEx('"', sHTML, nImageFileNamePos);
    sImageFileName := MidStr(sHTML, nImageFileNamePos, nDoubleQuotesPos - nImageFileNamePos);
    if not FileExists(sImagesDir + '\' + sImageFileName) then
      CopyFile(PChar(GetAppDataFolder + 'MyCouchDBClient\images\' + sImageFileName),
          PChar(sImagesDir + '\' + sImageFileName), FALSE);
    nImageRefPos := nDoubleQuotesPos + 1;
  end;
  SetLength(buffer, 0);

  // Копируем файл стилей
  sStylesDir := ExtractFilePath(htmlFileName) + 'styles';
  if not DirectoryExists(sStylesDir) then
    CreateDir(sStylesDir);
  sStylesFile := sStylesDir + '\style.css';
  if not FileExists(sStylesFile) then
    CopyFile(PChar(GetAppDataFolder + 'MyCouchDBClient\styles\style.css'),
        PChar(sStylesFile), FALSE);
  Result := True;
end;

function TMyCouchDBClientForm.ExportTo(exportType: TExportType; defaultFileName: string): Boolean;
var
  wordApp: _Application;
  sFileName, sHTMLFile, sDOCFile, sPDFFile: string;
  ovHTMLFile, ovDOCFile, ovFileFormat, ovCompatibilityMode, ovSaveChanges: OleVariant;
  maxWidth, pictureWidth: Single;
  pictureObject: InlineShape;
  i: Integer;
begin
  Result := False;
  sFileName := SelectExportFile(exportType, defaultFileName);
  if sFileName = '' then
    Exit;
  sHTMLFile := ChangeFileExt(sFileName, '.html');
  Result := CopyHTMLFiles(sHTMLFile);
  if not Result then
    Exit;
  if exportType = etHTML then begin
    ShellExecute(0, nil, PChar(sHTMLFile), nil, nil, SW_SHOW);
    Exit;
  end;
  wordApp := CoWordApplication.Create;
  wordApp.Visible := False;
  ovHTMLFile := sHTMLFile;
  wordApp.Documents.Open(ovHTMLFile, EmptyParam, EmptyParam, EmptyParam,
      EmptyParam, EmptyParam, EmptyParam, EmptyParam, EmptyParam, EmptyParam,
      EmptyParam, EmptyParam, EmptyParam, EmptyParam, EmptyParam, EmptyParam);
  if wordApp.ActiveWindow.View.SplitSpecial = wdPaneNone then
    wordApp.ActiveWindow.ActivePane.View.type_ := wdPrintView
  else
    wordApp.ActiveWindow.View.type_ := wdPrintView;
  with wordApp.ActiveDocument.PageSetup do
    maxWidth := PageWidth - LeftMargin - RightMargin;
  for i := 1 to wordApp.ActiveDocument.InlineShapes.Count do begin
    pictureObject := wordApp.ActiveDocument.InlineShapes.Item(i);
    pictureObject.LockAspectRatio := msoTrue;
    // Надо дождаться, пока свойство вступит в силу, иначе может не отработать
    while not (pictureObject.LockAspectRatio = msoTrue) do
      Sleep(1);
    if pictureObject.Width > maxWidth then begin
      pictureObject.Width := maxWidth;
    end;
    pictureObject.Range.Paragraphs.Item(1).Alignment := wdAlignParagraphCenter;
    if pictureObject.type_ = wdInlineShapeLinkedPicture then
      pictureObject.LinkFormat.SavePictureWithDocument := True;
  end;
  if exportType = etDOC then begin
    sDOCFile := ChangeFileExt(sFileName, '.docx');
    ovDOCFile := sDOCFile;
    ovFileFormat := wdFormatXMLDocument;
    ovCompatibilityMode := 14;
    wordApp.ActiveDocument.SaveAs2(ovDOCFile, ovFileFormat,
        EmptyParam, EmptyParam, EmptyParam, EmptyParam, EmptyParam, EmptyParam,
        EmptyParam, EmptyParam, EmptyParam, EmptyParam, EmptyParam, EmptyParam,
        EmptyParam, EmptyParam, ovCompatibilityMode);
    wordApp.Visible := True;
    Exit;
  end;
  sPDFFile := ChangeFileExt(sFileName, '.pdf');
  wordApp.ActiveDocument.ExportAsFixedFormat(sPDFFile, wdExportFormatPDF, True,
      wdExportOptimizeForPrint, wdExportAllDocument, 1, 1, wdExportDocumentContent,
      True, True, wdExportCreateNoBookmarks, True, True, True, EmptyParam);
  ovSaveChanges := wdDoNotSaveChanges;
  wordApp.ActiveDocument.Close(ovSaveChanges, EmptyParam, EmptyParam);
end;

procedure TMyCouchDBClientForm.ExportToHTMLActionExecute(Sender: TObject);
begin
  ExportTo(etHTML, GetAdmNo);
end;

procedure TMyCouchDBClientForm.ExportToDOCActionExecute(Sender: TObject);
begin
  ExportTo(etDOC, GetAdmNo);
end;

procedure TMyCouchDBClientForm.ExportToPDFActionExecute(Sender: TObject);
begin
  ExportTo(etPDF, GetAdmNo);
end;

end.
