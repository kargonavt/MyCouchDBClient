program MyCouchDBClient;

uses
  Forms,
  MyCouchDBClientFormUnit in 'MyCouchDBClientFormUnit.pas' {MyCouchDBClientForm},
  S101CatalogueUnit in 'S101CatalogueUnit.pas',
  S101TypesUnit in 'S101TypesUnit.pas',
  ShowPictureFormUnit in 'ShowPictureFormUnit.pas' {ShowPictureForm},
  AboutFormUnit in 'AboutFormUnit.pas',
  LoadBookOrMapFormUnit in 'LoadBookOrMapFormUnit.pas' {LoadBookOrMapForm},
  CouchDBUnit in 'CouchDBUnit.pas',
  QueryFormUnit in 'QueryFormUnit.pas' {QueryForm},
  ConnectionParamsFormUnit in 'ConnectionParamsFormUnit.pas' {ConnectionParamsForm},
  SelectCacheFolderFormUnit in 'SelectCacheFolderFormUnit.pas' {SelectCacheFolderForm},
  DOMEventHandlerUnit in 'DOMEventHandlerUnit.pas',
  ProgressFormUnit in 'ProgressFormUnit.pas' {ProgressForm},
  Office_TLB in '..\DMAPI\Office_TLB.pas',
  Word_TLB in '..\DMAPI\Word_TLB.pas';

{$R *.res}

begin
  Application.Initialize;
  CopyXdmxIni;
  Application.CreateForm(TMyCouchDBClientForm, MyCouchDBClientForm);
  //Application.CreateForm(TProgressForm, ProgressForm);
  //Application.CreateForm(TSelectCacheFolderForm, SelectCacheFolderForm);
  if not MyCouchDBClientForm.m_bOK then begin
    MyCouchDBClientForm.Release;
    Exit;
  end;
  Application.CreateForm(TShowPictureForm, ShowPictureForm);
  Application.CreateForm(TAboutForm, AboutForm);
//  Application.CreateForm(TConnectionParamsForm, ConnectionParamsForm);
//  Application.CreateForm(TQueryForm, QueryForm);
//  Application.CreateForm(TLoadBookOrMapForm, LoadBookOrMapForm);
  Application.Run;
end.
