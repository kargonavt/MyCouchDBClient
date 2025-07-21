unit SelectCacheFolderFormUnit;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, FileCtrl;

type
  TSelectCacheFolderForm = class(TForm)
    Label1: TLabel;
    edtCacheFolder: TEdit;
    btnSelectFolder: TButton;
    btnOK: TButton;
    btnCancel: TButton;
    constructor Create(AOwner: TComponent; sCacheFolder: string); overload;
    procedure btnSelectFolderClick(Sender: TObject);
    procedure btnOKClick(Sender: TObject);
    procedure edtCacheFolderChange(Sender: TObject);
  private
    procedure EnableButtons;
  public
    m_sCacheFolder: string;
  end;

var
  SelectCacheFolderForm: TSelectCacheFolderForm;

implementation

{$R *.dfm}

constructor TSelectCacheFolderForm.Create(AOwner: TComponent; sCacheFolder: string);
begin
  inherited Create(AOwner);
  m_sCacheFolder := sCacheFolder;
  edtCacheFolder.Text := m_sCacheFolder;
  EnableButtons;
end;

procedure TSelectCacheFolderForm.EnableButtons;
begin
  btnOK.Enabled := (edtCacheFolder.Text = '') or SysUtils.DirectoryExists(edtCacheFolder.Text);
end;

procedure TSelectCacheFolderForm.btnSelectFolderClick(Sender: TObject);
var
  sDirectory: string;
begin
  sDirectory := edtCacheFolder.Text;
  if not SysUtils.DirectoryExists(sDirectory) then
    sDirectory := '';
  if SelectDirectory(sDirectory, [sdAllowCreate, sdPerformCreate, sdPrompt], 0) then
    edtCacheFolder.Text := sDirectory;
end;

procedure TSelectCacheFolderForm.btnOKClick(Sender: TObject);
begin
  m_sCacheFolder := edtCacheFolder.Text;
end;

procedure TSelectCacheFolderForm.edtCacheFolderChange(Sender: TObject);
begin
  EnableButtons;
end;

end.
