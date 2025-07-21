unit ConnectionParamsFormUnit;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, CouchDBUnit, synautil, System.UITypes;

type
  TConnectionParamsForm = class(TForm)
    Label1: TLabel;
    edtBooksDB: TEdit;
    Label2: TLabel;
    edtGeoDB: TEdit;
    btnSave: TButton;
    btnCancel: TButton;
    Label3: TLabel;
    edtCouchDBServer: TEdit;
    Label4: TLabel;
    edtUserName: TEdit;
    Label5: TLabel;
    edtPassword: TEdit;
    Label6: TLabel;
    edtPort: TEdit;
    procedure btnSaveClick(Sender: TObject);
    constructor Create(AOwner: TComponent; couchDB: TCouchDB); overload;
    procedure ParamsChange(Sender: TObject);
  private
    m_couchDB: TCouchDB;
    procedure EnableButtons;
  public
    { Public declarations }
  end;

var
  ConnectionParamsForm: TConnectionParamsForm;

implementation

{$R *.dfm}

constructor TConnectionParamsForm.Create(AOwner: TComponent; couchDB: TCouchDB);
var
  Prot, User, Pass, Host, Port, Path, Para: string;
begin
  inherited Create(AOwner);
  m_couchDB := couchDB;
  ParseURL(m_couchDB.m_sServer, Prot, User, Pass, Host, Port, Path, Para);
  edtCouchDBServer.Text := Host;
  edtPort.Text := Port;
  edtUserName.Text := User;
  edtPassword.Text := Pass;
  edtBooksDB.Text := m_couchDB.m_sBooksDBName;
  edtGeoDB.Text := m_couchDB.m_sGeoDBName;
  EnableButtons;
end;

procedure TConnectionParamsForm.btnSaveClick(Sender: TObject);
var
  sServer, sBooksDB, sGeoDB: string;
  couchDB: TCouchDB;
begin
  ModalResult := mrNone;
  sServer := edtUserName.Text + ':' + edtPassword.Text + '@' +
      edtCouchDBServer.Text + ':' + edtPort.Text;
  sBooksDB := edtBooksDB.Text;
  sGeoDB := edtGeoDB.Text;
  couchDB := TCouchDB.Create(sServer, sBooksDB, sGeoDB);
  try
    if not couchDB.IsOK then begin
      if couchDB.m_nResultCode <> 404 then begin
        MessageDlg(couchDB.m_sResultString, mtError, [mbOK], 0);
        Exit;
      end;
      if MessageDlg(Format('База (%s, %s) не существует. Создать?',
          [couchDB.m_sBooksDBName, couchDB.m_sGeoDBName]),
          mtConfirmation, [mbYes, mbNo], 0) = mrYes then begin
        if not couchDB.CreateNewBooksAndGeoDB(couchDB.m_sBooksDBName,
            couchDB.m_sGeoDBName, ExtractFilePath(Application.ExeName)) then begin
          MessageDlg(couchDB.m_sResultString, mtError, [mbOK], 0);
          Exit;
        end;
      end
      else
        Exit;
    end;
    m_couchDB.m_sServer := couchDB.m_sServer;
    m_couchDB.m_sBooksDBName := couchDB.m_sBooksDBName;
    m_couchDB.m_sGeoDBName := couchDB.m_sGeoDBName;
    ModalResult := mrOK;
  finally
    couchDB.Free;
  end;
end;

procedure TConnectionParamsForm.EnableButtons;
begin
  btnSave.Enabled := (edtCouchDBServer.Text <> '') and (edtPort.Text <> '') and
      (edtUserName.Text <> '') and (edtPassword.Text <> '') and
      (edtBooksDB.Text <> '') and (edtGeoDB.Text <> '');
end;

procedure TConnectionParamsForm.ParamsChange(Sender: TObject);
begin
  EnableButtons;
end;

end.
