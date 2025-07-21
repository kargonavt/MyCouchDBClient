object QueryForm: TQueryForm
  Left = 192
  Top = 125
  BorderStyle = bsDialog
  Caption = #1042#1099#1087#1086#1083#1085#1077#1085#1080#1077' '#1079#1072#1087#1088#1086#1089#1072
  ClientHeight = 459
  ClientWidth = 410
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
    Width = 37
    Height = 13
    Caption = #1047#1072#1087#1088#1086#1089
  end
  object memoQuery: TMemo
    Left = 16
    Top = 40
    Width = 377
    Height = 89
    ScrollBars = ssVertical
    TabOrder = 0
  end
  object btnExecuteQuery: TButton
    Left = 16
    Top = 144
    Width = 137
    Height = 25
    Caption = #1042#1099#1087#1086#1083#1085#1080#1090#1100' '#1079#1072#1087#1088#1086#1089
    TabOrder = 1
    OnClick = btnExecuteQueryClick
  end
  object memoLog: TMemo
    Left = 16
    Top = 184
    Width = 377
    Height = 217
    ScrollBars = ssBoth
    TabOrder = 2
    WordWrap = False
  end
  object btnClearLog: TButton
    Left = 288
    Top = 144
    Width = 107
    Height = 25
    Caption = #1054#1095#1080#1089#1090#1080#1090#1100' Log'
    TabOrder = 3
    OnClick = btnClearLogClick
  end
  object btnClose: TButton
    Left = 156
    Top = 416
    Width = 75
    Height = 25
    Cancel = True
    Caption = #1047#1072#1082#1088#1099#1090#1100
    Default = True
    TabOrder = 4
    OnClick = btnCloseClick
  end
end
