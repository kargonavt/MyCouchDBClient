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
    chbxUseInternet: TCheckBox;
    constructor Create(AOwner: TComponent; sCacheFolder: string; bUseInternet: Boolean); overload;
    procedure btnSelectFolderClick(Sender: TObject);
    procedure edtCacheFolderChange(Sender: TObject);
  private
    procedure EnableButtons;
  end;

var
  SelectCacheFolderForm: TSelectCacheFolderForm;

implementation

{$R *.dfm}

constructor TSelectCacheFolderForm.Create(AOwner: TComponent; sCacheFolder: string; bUseInternet: Boolean);
begin
  inherited Create(AOwner);
  edtCacheFolder.Text := sCacheFolder;
  chbxUseInternet.Checked := bUseInternet;
  EnableButtons;
end;

procedure TSelectCacheFolderForm.EnableButtons;
begin
  btnOK.Enabled := (edtCacheFolder.Text = '') or SysUtils.DirectoryExists(edtCacheFolder.Text);
  chbxUseInternet.Enabled := btnOK.Enabled;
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

procedure TSelectCacheFolderForm.edtCacheFolderChange(Sender: TObject);
begin
  EnableButtons;
end;

end.
