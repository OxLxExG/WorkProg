object JDTypeFormGamma: TJDTypeFormGamma
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = #1053#1072#1087#1088#1072#1074#1083#1103#1102#1097#1072#1103' '#1080' '#1075#1072#1084#1084#1072'-'#1087#1072#1083#1080#1090#1088#1072' (LWD121)'
  ClientHeight = 338
  ClientWidth = 520
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 13
  object Bevel1: TBevel
    Left = 8
    Top = 72
    Width = 504
    Height = 2
    Shape = bsTopLine
  end
  object lblSelectedNode: TLabel
    Left = 12
    Top = 80
    Width = 158
    Height = 13
    Caption = #1042#1099#1073#1088#1072#1085#1085#1099#1081' '#1091#1079#1077#1083': 1 / 7 (0.0%)'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -11
    Font.Name = 'Segoe UI'
    Font.Style = [fsBold]
    ParentFont = False
  end
  object lblAlpha: TLabel
    Left = 240
    Top = 80
    Width = 80
    Height = 13
    Caption = #1055#1088#1086#1079#1088#1072#1095#1085#1086#1089#1090#1100':'
  end
  object lblAlphaVal: TLabel
    Left = 395
    Top = 80
    Width = 18
    Height = 13
    Alignment = taRightJustify
    Caption = '255'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -11
    Font.Name = 'Segoe UI'
    Font.Style = [fsBold]
    ParentFont = False
  end
  object lblGamma: TLabel
    Left = 240
    Top = 146
    Width = 36
    Height = 13
    Caption = #1043#1072#1084#1084#1072':'
  end
  object lblGammaVal: TLabel
    Left = 395
    Top = 146
    Width = 21
    Height = 13
    Alignment = taRightJustify
    Caption = '1.05'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -11
    Font.Name = 'Segoe UI'
    Font.Style = [fsBold]
    ParentFont = False
  end
  object lblContrast: TLabel
    Left = 240
    Top = 210
    Width = 51
    Height = 13
    Caption = #1050#1086#1085#1090#1088#1072#1089#1090':'
  end
  object lblContrastVal: TLabel
    Left = 389
    Top = 210
    Width = 30
    Height = 13
    Alignment = taRightJustify
    Caption = '+15%'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -11
    Font.Name = 'Segoe UI'
    Font.Style = [fsBold]
    ParentFont = False
  end
  object Bevel2: TBevel
    Left = 454
    Top = 80
    Width = 2
    Height = 248
    Shape = bsLeftLine
  end
  object cbPresets: TComboBox
    Left = 8
    Top = 8
    Width = 504
    Height = 21
    Style = csDropDownList
    ItemIndex = 0
    TabOrder = 0
    Text = #1048#1084#1080#1076#1078' '#1087#1083#1086#1090#1085#1086#1089#1090#1080' (LWD Amber / Copper)'
    OnChange = cbPresetsChange
    OnCloseUp = AllCloseUp
    OnDropDown = AllDropDown
    Items.Strings = (
      #1048#1084#1080#1076#1078' '#1087#1083#1086#1090#1085#1086#1089#1090#1080' (LWD Amber / Copper)'
      #1048#1084#1080#1076#1078' '#1087#1088#1086#1092#1080#1083#1103' '#1082#1072#1074#1077#1088#1085#1086#1084#1077#1088#1072' (Rainbow / Jet)'
      #1048#1084#1080#1076#1078' '#1087#1086#1088#1080#1089#1090#1086#1089#1090#1080' / '#1040#1082#1091#1089#1090#1080#1082#1072' (Azurite Blue)'
      #1050#1088#1086#1089#1089#1086#1074#1077#1088' '#1043#1072#1079' / '#1043#1083#1080#1085#1072' ('#1051#1080#1090#1086#1083#1086#1075#1080#1103')'
      #1055#1086#1087#1088#1072#1074#1082#1072' '#1087#1083#1086#1090#1085#1086#1089#1090#1080' ('#1041#1080#1087#1086#1083#1103#1088#1085#1072#1103' '#1041#1091#1088#1099#1081'/'#1057#1080#1085#1080#1081')'
      #1058#1077#1087#1083#1086#1074#1086#1081' (Ironbow / FLIR)'
      #1043#1088#1072#1076#1072#1094#1080#1080' '#1089#1077#1088#1086#1075#1086' (256 '#1091#1088#1086#1074#1085#1077#1081')')
  end
  object pbGradient: TPaintBox32
    Left = 8
    Top = 36
    Width = 504
    Height = 32
    TabOrder = 1
    OnMouseDown = pbGradientMouseDown
    OnMouseMove = pbGradientMouseMove
    OnMouseUp = pbGradientMouseUp
    OnPaintBuffer = pbGradientPaintBuffer
  end
  object clSelectedColor: TColorPickerGTK
    Left = 12
    Top = 100
    Width = 210
    Height = 195
    Hue = 0.017156863585114480
    Saturation = 0.544000029563903800
    SelectedColor = -360334
    Value = 0.980392158031463600
    OnChanged = clSelectedColorChange
    TabOrder = 2
  end
  object tbAlpha: TTrackBar
    Left = 235
    Top = 100
    Width = 190
    Height = 30
    Max = 255
    Position = 255
    TabOrder = 3
    ThumbLength = 16
    TickStyle = tsNone
    OnChange = tbAlphaChange
  end
  object tbGamma: TTrackBar
    Left = 235
    Top = 164
    Width = 190
    Height = 30
    Max = 300
    Min = 20
    Position = 105
    TabOrder = 4
    ThumbLength = 16
    TickStyle = tsNone
    OnChange = tbGammaChange
  end
  object tbContrast: TTrackBar
    Left = 235
    Top = 228
    Width = 190
    Height = 30
    Max = 50
    Min = -50
    Position = 15
    TabOrder = 5
    ThumbLength = 16
    TickStyle = tsNone
    OnChange = tbContrastChange
  end
  object btnDelNode: TButton
    Left = 12
    Top = 302
    Width = 80
    Height = 25
    Caption = #1059#1076#1072#1083#1080#1090#1100
    TabOrder = 6
    OnClick = btnDelNodeClick
  end
  object btnReverse: TButton
    Left = 98
    Top = 302
    Width = 65
    Height = 25
    Hint = #1048#1085#1074#1077#1088#1089#1080#1103' '#1085#1072#1087#1088#1072#1074#1083#1077#1085#1080#1103' '#1091#1079#1083#1086#1074
    Caption = #1056#1077#1074#1077#1088#1089
    ParentShowHint = False
    ShowHint = True
    TabOrder = 7
    OnClick = btnReverseClick
  end
  object btnDistribute: TButton
    Left = 169
    Top = 302
    Width = 75
    Height = 25
    Hint = #1056#1072#1074#1085#1086#1084#1077#1088#1085#1086' '#1088#1072#1089#1087#1088#1077#1076#1077#1083#1080#1090#1100' '#1091#1079#1083#1099
    Caption = #1042#1099#1088#1086#1074#1085#1103#1090#1100
    ParentShowHint = False
    ShowHint = True
    TabOrder = 8
    OnClick = btnDistributeClick
  end
  object pb: TPaintBox32
    Left = 468
    Top = 80
    Width = 44
    Height = 248
    TabOrder = 9
    OnPaintBuffer = pbPaintBuffer
  end
end
