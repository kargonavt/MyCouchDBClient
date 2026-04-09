object SelectCacheFolderForm: TSelectCacheFolderForm
  Left = 192
  Top = 125
  Caption = #1053#1072#1089#1090#1088#1086#1081#1082#1072' '#1088#1072#1089#1090#1088#1086#1074#1086#1075#1086' '#1082#1101#1096#1072
  ClientHeight = 152
  ClientWidth = 370
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  OldCreateOrder = False
  PixelsPerInch = 96
  TextHeight = 13
  object Label1: TLabel
    Left = 16
    Top = 16
    Width = 184
    Height = 13
    Caption = #1055#1072#1087#1082#1072', '#1089#1086#1076#1077#1088#1078#1072#1097#1072#1103' '#1088#1072#1089#1090#1088#1086#1074#1099#1081' '#1082#1101#1096
  end
  object edtCacheFolder: TEdit
    Left = 16
    Top = 40
    Width = 305
    Height = 21
    TabOrder = 0
    OnChange = edtCacheFolderChange
  end
  object btnSelectFolder: TButton
    Left = 328
    Top = 40
    Width = 25
    Height = 25
    Caption = '...'
    TabOrder = 1
    OnClick = btnSelectFolderClick
  end
  object btnOK: TButton
    Left = 88
    Top = 112
    Width = 75
    Height = 25
    Caption = 'OK'
    ModalResult = 1
    TabOrder = 2
  end
  object btnCancel: TButton
    Left = 176
    Top = 112
    Width = 75
    Height = 25
    Cancel = True
    Caption = #1054#1090#1084#1077#1085#1072
    Default = True
    ModalResult = 2
    TabOrder = 3
  end
  object chbxUseInternet: TCheckBox
    Left = 16
    Top = 75
    Width = 147
    Height = 17
    Caption = #1048#1089#1087#1086#1083#1100#1079#1086#1074#1072#1090#1100' '#1048#1085#1090#1077#1088#1085#1077#1090
    TabOrder = 4
  end
end
