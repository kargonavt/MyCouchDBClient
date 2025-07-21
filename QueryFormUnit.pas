unit QueryFormUnit;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, CouchDBUnit, System.UITypes;

type
  TQueryForm = class(TForm)
    Label1: TLabel;
    memoQuery: TMemo;
    btnExecuteQuery: TButton;
    memoLog: TMemo;
    btnClearLog: TButton;
    btnClose: TButton;
    procedure btnExecuteQueryClick(Sender: TObject);
    procedure btnClearLogClick(Sender: TObject);
    procedure btnCloseClick(Sender: TObject);
  private
    procedure UpdateLog;
  public
    m_couchDB: TCouchDB;
  end;

var
  QueryForm: TQueryForm;

implementation

{$R *.dfm}

procedure TQueryForm.btnExecuteQueryClick(Sender: TObject);
var
  sURL: string;
begin
  sURL := memoQuery.Lines.Text;
  if not m_couchDB.RunQuery(sURL) then begin
    MessageDlg(m_couchDB.m_sResultString, mtError, [mbOK], 0);
    Exit;
  end;
  UpdateLog;
end;

procedure TQueryForm.btnClearLogClick(Sender: TObject);
begin
  memoLog.Lines.Clear;
end;

procedure TQueryForm.UpdateLog;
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

procedure TQueryForm.btnCloseClick(Sender: TObject);
begin
  Close;
end;

end.
