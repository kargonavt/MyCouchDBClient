object LoadBookOrMapForm: TLoadBookOrMapForm
  Left = 192
  Top = 125
  BorderStyle = bsDialog
  Caption = #1047#1072#1075#1088#1091#1079#1082#1072' '#1082#1085#1080#1075#1080' '#1074' '#1073#1072#1079#1091
  ClientHeight = 436
  ClientWidth = 371
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  OldCreateOrder = False
  OnCreate = FormCreate
  PixelsPerInch = 96
  TextHeight = 13
  object btnLoad: TButton
    Left = 16
    Top = 56
    Width = 121
    Height = 25
    Caption = #1047#1072#1075#1088#1091#1079#1080#1090#1100' '#1092#1072#1081#1083
    Enabled = False
    TabOrder = 0
    OnClick = btnLoadClick
  end
  object btnSelectFile: TButton
    Left = 320
    Top = 16
    Width = 33
    Height = 25
    Caption = '...'
    TabOrder = 1
    OnClick = btnSelectFileClick
  end
  object edtFileName: TEdit
    Left = 16
    Top = 16
    Width = 297
    Height = 21
    TabOrder = 2
  end
  object memoLog: TMemo
    Left = 16
    Top = 88
    Width = 337
    Height = 297
    ScrollBars = ssBoth
    TabOrder = 3
    WordWrap = False
  end
  object btnClearLog: TButton
    Left = 248
    Top = 56
    Width = 107
    Height = 25
    Caption = #1054#1095#1080#1089#1090#1080#1090#1100' Log'
    TabOrder = 4
    OnClick = btnClearLogClick
  end
  object btnClose: TButton
    Left = 148
    Top = 400
    Width = 75
    Height = 25
    Cancel = True
    Caption = #1047#1072#1082#1088#1099#1090#1100
    Default = True
    TabOrder = 5
    OnClick = btnCloseClick
  end
  object OpenDialog1: TOpenDialog
    Left = 328
    Top = 400
  end
end
