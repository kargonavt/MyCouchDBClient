object ConnectionParamsForm: TConnectionParamsForm
  Left = 192
  Top = 125
  Caption = #1055#1072#1088#1072#1084#1077#1090#1088#1099' '#1089#1086#1077#1076#1080#1085#1077#1085#1080#1103' '#1089' '#1041#1044
  ClientHeight = 263
  ClientWidth = 330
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
    Top = 144
    Width = 51
    Height = 13
    Caption = #1041#1072#1079#1072' '#1082#1085#1080#1075
  end
  object Label2: TLabel
    Left = 16
    Top = 176
    Width = 93
    Height = 13
    Caption = #1041#1072#1079#1072' '#1075#1077#1086#1086#1073#1098#1077#1082#1090#1086#1074
  end
  object Label3: TLabel
    Left = 16
    Top = 16
    Width = 37
    Height = 13
    Caption = #1057#1077#1088#1074#1077#1088
  end
  object Label4: TLabel
    Left = 16
    Top = 80
    Width = 73
    Height = 13
    Caption = #1055#1086#1083#1100#1079#1086#1074#1072#1090#1077#1083#1100
  end
  object Label5: TLabel
    Left = 16
    Top = 112
    Width = 38
    Height = 13
    Caption = #1055#1072#1088#1086#1083#1100
  end
  object Label6: TLabel
    Left = 16
    Top = 48
    Width = 25
    Height = 13
    Caption = #1055#1086#1088#1090
  end
  object edtBooksDB: TEdit
    Left = 192
    Top = 144
    Width = 121
    Height = 21
    TabOrder = 4
    OnChange = ParamsChange
  end
  object edtGeoDB: TEdit
    Left = 192
    Top = 176
    Width = 121
    Height = 21
    TabOrder = 5
    OnChange = ParamsChange
  end
  object btnSave: TButton
    Left = 56
    Top = 216
    Width = 97
    Height = 25
    Caption = #1057#1086#1093#1088#1072#1085#1080#1090#1100
    Default = True
    ModalResult = 1
    TabOrder = 6
    OnClick = btnSaveClick
  end
  object btnCancel: TButton
    Left = 176
    Top = 216
    Width = 97
    Height = 25
    Cancel = True
    Caption = #1054#1090#1084#1077#1085#1072
    ModalResult = 2
    TabOrder = 7
  end
  object edtCouchDBServer: TEdit
    Left = 192
    Top = 16
    Width = 121
    Height = 21
    TabOrder = 0
    OnChange = ParamsChange
  end
  object edtUserName: TEdit
    Left = 192
    Top = 80
    Width = 121
    Height = 21
    TabOrder = 2
    OnChange = ParamsChange
  end
  object edtPassword: TEdit
    Left = 192
    Top = 112
    Width = 121
    Height = 21
    PasswordChar = '*'
    TabOrder = 3
    OnChange = ParamsChange
  end
  object edtPort: TEdit
    Left = 192
    Top = 48
    Width = 121
    Height = 21
    TabOrder = 1
    OnChange = ParamsChange
  end
end
