--!strict
-- Pluto UI Library Type Definitions

export type Scheme = {
    BackgroundColor: Color3,
    MainColor: Color3,
    AccentColor: Color3,
    OutlineColor: Color3,
    FontColor: Color3,
    Font: Font,
    RedColor: Color3,
    DestructiveColor: Color3,
    DarkColor: Color3,
    WhiteColor: Color3,
    BackgroundImage: string | number,
}

export type WindowProfileOptions = {
    Enabled: boolean?,
    Name: string?,
    Subtitle: string?,
    Badge: string?,
    Avatar: (string | number)?,
}

export type LoadingOptions = {
    Enabled: boolean?,
    Title: string?,
    Subtitle: string?,
    Logo: (string | number)?,
    Icon: (string | number)?,
    Image: (string | number)?,
    Blur: boolean?,
    BlurStrength: ("Light" | "Medium" | "Heavy" | string)?,
    Duration: number?,
    Steps: { string }?,
    Width: number?,
    OnComplete: (() -> ())?,
}

export type LoadingCard = {
    Progress: number,
    Finished: boolean,
    Destroyed: boolean,
    Root: Frame,
    SetProgress: (self: LoadingCard, Alpha: number, StatusText: string?) -> (),
    SetStep: (self: LoadingCard, Current: number, Total: number, StatusText: string?) -> (),
    SetStatus: (self: LoadingCard, StatusText: string) -> (),
    SetTitle: (self: LoadingCard, TitleText: string) -> (),
    Finish: (self: LoadingCard, OnComplete: (() -> ())?) -> (),
    Destroy: (self: LoadingCard) -> (),
}

export type WindowOptions = {
    Title: string?,
    Footer: string?,
    Icon: (string | number)?,
    IconSize: UDim2?,
    Position: UDim2?,
    Size: UDim2?,
    SidebarWidth: number?,
    AutoShow: boolean?,
    Center: boolean?,
    Resizable: boolean?,
    AlwaysOnTop: boolean?,
    CornerRadius: number?,
    NotifySide: ("Left" | "Right" | "TopLeft" | "TopRight" | "BottomLeft" | "BottomRight" | string)?,
    ShowCustomCursor: boolean?,
    GlobalSearch: boolean?,
    Font: (Enum.Font | Font)?,
    ToggleKeybind: Enum.KeyCode?,
    ShowMobileButtons: boolean?,
    ShowFloatingToggle: boolean?,
    ForceMobileButtons: boolean?,
    BackgroundImage: (string | number)?,
    Blur: boolean?,
    BlurStrength: ("Light" | "Medium" | "Heavy" | string)?,
    BlurIntensity: number?,
    Glow: boolean?,
    HoverOutline: boolean?,
    PageStyle: ("Default" | "IconOnly" | "TextOnly" | string)?,
    Loading: LoadingOptions?,
    Profile: WindowProfileOptions?,
}

export type TabOptions = {
    Name: string,
    Icon: (string | number)?,
    IconName: (string | number)?,
    Description: string?,
    Section: string?,
    Badge: (string | number)?,
    AutoBadge: boolean?,
    SubTabs: boolean?,
    Pages: boolean?,
    PageStyle: ("Default" | "IconOnly" | "TextOnly" | string)?,
}

export type CategoryOptions = {
    Name: string,
    Icon: (string | number)?,
    IconName: (string | number)?,
    Subtitle: string?,
    Description: string?,
    ModuleCount: number?,
}

export type ModuleOptions = {
    Name: string?,
    Description: string?,
    Default: boolean?,
    Pinned: boolean?,
    Expanded: boolean?,
    Column: (1 | 2 | 3)?,
    Keybind: (string | Enum.KeyCode)?,
    KeybindMode: ("Always" | "Toggle" | "Hold")?,
    Disabled: boolean?,
    Visible: boolean?,
    Callback: ((Value: boolean) -> ())?,
    Changed: ((Value: boolean) -> ())?,
}

export type GroupboxOptions = {
    Side: (number | "Left" | "Center" | "Right" | string)?,
    Column: (1 | 2 | 3)?,
    Name: string?,
    IconName: (string | number)?,
    Description: string?,
    Underline: boolean?,
    Visible: boolean?,
    Collapsed: boolean?,
    DisableCollapsing: boolean?,
    MaxHeight: number?,
}

export type ToggleOptions = {
    Text: string?,
    Description: string?,
    Default: boolean?,
    Disabled: boolean?,
    Visible: boolean?,
    Risky: boolean?,
    Tooltip: string?,
    DisabledTooltip: string?,
    Callback: ((Value: boolean) -> ())?,
    Changed: ((Value: boolean) -> ())?,
}

export type SliderOptions = {
    Text: string?,
    Description: string?,
    Default: number?,
    Min: number,
    Max: number,
    Rounding: number?,
    Prefix: string?,
    Suffix: string?,
    Disabled: boolean?,
    Visible: boolean?,
    AllowRightClickInput: boolean?,
    Tooltip: string?,
    Callback: ((Value: number) -> ())?,
    Changed: ((Value: number) -> ())?,
}

export type DropdownValueItem = string | number | {
    Icon: (string | number)?,
    Value: any,
    Display: string?,
}

export type DropdownOptions = {
    Text: string?,
    Description: string?,
    Placeholder: string?,
    Values: { DropdownValueItem }?,
    DisabledValues: { any }?,
    Default: any?,
    Multi: boolean?,
    Searchable: boolean?,
    Expandable: boolean?,
    MaxVisibleDropdownItems: number?,
    SpecialType: ("Player" | "Team")?,
    ExcludeLocalPlayer: boolean?,
    AllowNull: boolean?,
    Disabled: boolean?,
    Visible: boolean?,
    Tooltip: string?,
    Callback: ((Value: any) -> ())?,
    Changed: ((Value: any) -> ())?,
}

export type InputOptions = {
    Text: string?,
    Description: string?,
    Default: string?,
    Finished: boolean?,
    Numeric: boolean?,
    ClearTextOnFocus: boolean?,
    ClearTextOnBlur: boolean?,
    Placeholder: string?,
    AllowEmpty: boolean?,
    EmptyReset: string?,
    Disabled: boolean?,
    Visible: boolean?,
    Tooltip: string?,
    Callback: ((Value: string) -> ())?,
    Changed: ((Value: string) -> ())?,
    VerifyValue: ((Value: string) -> boolean)?,
}

export type ButtonOptions = {
    Text: string?,
    Func: (() -> ())?,
    Callback: (() -> ())?,
    DoubleClick: boolean?,
    HoldDuration: number?,
    HoldTime: number?,
    Risky: boolean?,
    Disabled: boolean?,
    Visible: boolean?,
    Tooltip: string?,
    DisabledTooltip: string?,
}

export type DraggableLabelOptions = {
    Idx: string?,
    Title: string?,
    Badge: string?,
    Icon: (string | number)?,
    Text: string?,
    Position: UDim2?,
    MinWidth: number?,
    Horizontal: boolean?,
    Visible: boolean?,
    Locked: boolean?,
    Items: { { Key: string, Value: any, Icon: (string | number)? } }?,
}

export type DraggableLabel = {
    Idx: string,
    Frame: Frame,
    Locked: boolean,
    Collapsed: boolean,
    SetTitle: (self: DraggableLabel, Title: string) -> (),
    SetText: (self: DraggableLabel, Text: string) -> (),
    SetVisible: (self: DraggableLabel, Visible: boolean) -> (),
    SetLocked: (self: DraggableLabel, Locked: boolean) -> (),
    AddItem: (self: DraggableLabel, Key: string, Value: any, Icon: (string | number)?) -> any,
    UpdateItem: (self: DraggableLabel, Key: string, Value: any) -> (),
    RemoveItem: (self: DraggableLabel, Key: string) -> (),
    Destroy: (self: DraggableLabel) -> (),
}

export type ColorPickerOptions = {
    Text: string?,
    Title: string?,
    Description: string?,
    Default: Color3?,
    Transparency: number?,
    Callback: ((Value: Color3) -> ())?,
    Changed: ((Value: Color3) -> ())?,
}

export type KeyPickerOptions = {
    Text: string?,
    Description: string?,
    Default: (string | Enum.KeyCode)?,
    DefaultModifiers: { string }?,
    Mode: ("Always" | "Toggle" | "Hold")?,
    Modes: { string }?,
    SyncToggleState: boolean?,
    NoUI: boolean?,
    Callback: ((State: boolean) -> ())?,
    ChangedCallback: ((Key: string, Modifiers: { string }) -> ())?,
    Changed: ((Key: string, Modifiers: { string }) -> ())?,
    Clicked: ((State: boolean) -> ())?,
}

export type NotifyOptions = {
    Title: string?,
    Description: string?,
    Time: number?,
    Icon: (string | number)?,
    SoundId: (string | number)?,
    Volume: number?,
    Closable: boolean?,
}

export type DialogFooterButton = {
    Title: string,
    Variant: ("Primary" | "Secondary" | "Destructive")?,
    Order: number?,
    Callback: (() -> ())?,
}

export type DialogOptions = {
    Title: string?,
    Description: string?,
    AutoDismiss: boolean?,
    OutsideClickDismiss: boolean?,
    FooterButtons: { [string]: DialogFooterButton }?,
}

export type ColorPicker = {
    Type: "ColorPicker",
    Idx: string,
    Value: Color3,
    Transparency: number?,
    Display: (self: ColorPicker) -> (),
    SetValue: (self: ColorPicker, HSV: { number }, Transparency: number?) -> (),
    SetValueRGB: (self: ColorPicker, Color: Color3, Transparency: number?) -> (),
    OnChanged: (self: ColorPicker, Func: (Value: Color3) -> ()) -> (),
    Destroy: (self: ColorPicker) -> (),
}

export type KeyPicker = {
    Type: "KeyPicker",
    Idx: string,
    Value: string,
    Mode: string,
    Toggled: boolean,
    GetState: (self: KeyPicker) -> boolean,
    SetValue: (self: KeyPicker, Data: any) -> (),
    SetText: (self: KeyPicker, Text: string) -> (),
    SetMenuVisibility: (self: KeyPicker, Visible: boolean) -> (),
    OnChanged: (self: KeyPicker, Func: (Key: string, Modifiers: { string }) -> ()) -> (),
    OnClick: (self: KeyPicker, Func: (State: boolean) -> ()) -> (),
    Destroy: (self: KeyPicker) -> (),
}

export type Toggle = ElementContainer<Toggle> & {
    Type: "Toggle",
    Idx: string,
    Value: boolean,
    Disabled: boolean,
    Visible: boolean,
    SetValue: (self: Toggle, Val: boolean) -> (),
    OnChanged: (self: Toggle, Func: (Value: boolean) -> ()) -> (),
    SetDisabled: (self: Toggle, Disabled: boolean) -> (),
    SetVisible: (self: Toggle, Visible: boolean) -> (),
    SetText: (self: Toggle, Text: string) -> (),
    AddColorPicker: (self: Toggle, Idx: string, Info: ColorPickerOptions) -> Toggle,
    AddKeyPicker: (self: Toggle, Idx: string, Info: KeyPickerOptions) -> Toggle,
    AddSetting: (self: Toggle, Info: { Title: string?, Width: number? }?) -> ElementContainer<any>,
    AddSettings: (self: Toggle, Info: { Title: string?, Width: number? }?) -> ElementContainer<any>,
    Destroy: (self: Toggle) -> (),
}

export type Slider = {
    Type: "Slider",
    Idx: string,
    Value: number,
    Min: number,
    Max: number,
    SetValue: (self: Slider, Val: number) -> (),
    SetMin: (self: Slider, Val: number) -> (),
    SetMax: (self: Slider, Val: number) -> (),
    SetPrefix: (self: Slider, Prefix: string) -> (),
    SetSuffix: (self: Slider, Suffix: string) -> (),
    SetText: (self: Slider, Text: string) -> (),
    SetDisabled: (self: Slider, Disabled: boolean) -> (),
    SetVisible: (self: Slider, Visible: boolean) -> (),
    OnChanged: (self: Slider, Func: (Value: number) -> ()) -> (),
    Destroy: (self: Slider) -> (),
}

export type Dropdown = {
    Type: "Dropdown",
    Idx: string,
    Value: any,
    Values: { any },
    Multi: boolean,
    SetValue: (self: Dropdown, Val: any) -> (),
    SetValues: (self: Dropdown, Values: { any }) -> (),
    AddValues: (self: Dropdown, Values: { any }) -> (),
    SetDisabledValues: (self: Dropdown, DisabledValues: { any }) -> (),
    GetActiveValues: (self: Dropdown, ReturnCount: boolean?) -> any,
    SetDisabled: (self: Dropdown, Disabled: boolean) -> (),
    SetVisible: (self: Dropdown, Visible: boolean) -> (),
    SetText: (self: Dropdown, Text: string) -> (),
    OpenModal: (self: Dropdown) -> (),
    OnChanged: (self: Dropdown, Func: (Value: any) -> ()) -> (),
    Destroy: (self: Dropdown) -> (),
}

export type Input = {
    Type: "Input",
    Idx: string,
    Value: string,
    SetValue: (self: Input, Val: string) -> (),
    SetText: (self: Input, Text: string) -> (),
    SetDisabled: (self: Input, Disabled: boolean) -> (),
    SetVisible: (self: Input, Visible: boolean) -> (),
    OnChanged: (self: Input, Func: (Value: string) -> ()) -> (),
    Destroy: (self: Input) -> (),
}

export type Button = {
    Type: "Button",
    Text: string,
    AddButton: (self: Button, InfoOrText: ButtonOptions | string, Callback: (() -> ())?) -> Button,
    SetText: (self: Button, Text: string) -> (),
    SetDisabled: (self: Button, Disabled: boolean) -> (),
    SetVisible: (self: Button, Visible: boolean) -> (),
    Destroy: (self: Button) -> (),
}

export type Label = {
    Type: "Label",
    Text: string,
    TextLabel: TextLabel,
    SetText: (self: Label, Text: string) -> (),
    SetVisible: (self: Label, Visible: boolean) -> (),
    AddColorPicker: (self: Label, Idx: string, Info: ColorPickerOptions) -> Label,
    AddKeyPicker: (self: Label, Idx: string, Info: KeyPickerOptions) -> Label,
    Destroy: (self: Label) -> (),
}

export type ElementContainer<Self> = {
    AddDivider: (self: Self, Text: string?) -> any,
    AddLabel: (self: Self, ...any) -> Label,
    AddToggle: (self: Self, Idx: string, Info: ToggleOptions) -> Toggle,
    AddCheckbox: (self: Self, Idx: string, Info: ToggleOptions) -> Toggle,
    AddSlider: (self: Self, Idx: string, Info: SliderOptions) -> Slider,
    AddDropdown: (self: Self, Idx: string, Info: DropdownOptions) -> Dropdown,
    AddInput: (self: Self, Idx: string, Info: InputOptions) -> Input,
    AddButton: (self: Self, InfoOrText: ButtonOptions | string, Callback: (() -> ())?) -> Button,
    AddHoldButton: (self: Self, InfoOrText: ButtonOptions | string, DurationOrFunc: any?, MaybeFunc: (() -> ())?) -> Button,
    AddGroupbox: (self: Self, InfoOrName: string | { Name: string?, IconName: any?, Collapsed: boolean?, Visible: boolean? }, Collapsed: boolean?) -> any,
    AddColorPicker: (self: Self, Idx: string, Info: ColorPickerOptions) -> ColorPicker,
    AddKeyPicker: (self: Self, Idx: string, Info: KeyPickerOptions) -> KeyPicker,
    AddDependencyBox: (self: Self) -> DependencyBox,
}

export type DependencyBox = ElementContainer<DependencyBox> & {
    SetupDependencies: (self: DependencyBox, Dependencies: { { any } }) -> (),
    Update: (self: DependencyBox) -> (),
    Destroy: (self: DependencyBox) -> (),
}

export type Module = ElementContainer<Module> & {
    Type: "Toggle",
    IsModule: true,
    Idx: string,
    Name: string,
    Description: string,
    Value: boolean,
    Pinned: boolean,
    Expanded: boolean,
    SetValue: (self: Module, Val: boolean) -> (),
    SetPinned: (self: Module, Pinned: boolean) -> (),
    SetExpanded: (self: Module, Expanded: boolean) -> (),
    SetVisible: (self: Module, Visible: boolean) -> (),
    SetDisabled: (self: Module, Disabled: boolean) -> (),
    OnChanged: (self: Module, Func: (Value: boolean) -> ()) -> (),
    Destroy: (self: Module) -> (),
}

export type Groupbox = ElementContainer<Groupbox> & {
    Type: "Groupbox",
    Name: string,
    Collapsed: boolean,
    SetCollapsed: (self: Groupbox, Collapsed: boolean) -> (),
    SetVisible: (self: Groupbox, Visible: boolean) -> (),
    Destroy: (self: Groupbox) -> (),
}

export type TabboxTab = ElementContainer<TabboxTab> & {
    Name: string,
    Show: (self: TabboxTab) -> (),
}

export type Tabbox = {
    Name: string?,
    AddTab: (self: Tabbox, Name: string) -> TabboxTab,
}

export type Page = {
    Modules: { Module },
    ModuleCount: number,
    Groupboxes: { [string]: Groupbox },
    Tabboxes: { Tabbox },
    AddModule: (self: Page, Idx: string | ModuleOptions, Info: ModuleOptions?) -> Module,
    AddGroupbox: (self: Page, Info: GroupboxOptions) -> Groupbox,
    AddLeftGroupbox: (self: Page, Name: string, IconName: string?, Visible: boolean?, Collapsed: boolean?, DisableCollapsing: boolean?) -> Groupbox,
    AddRightGroupbox: (self: Page, Name: string, IconName: string?, Visible: boolean?, Collapsed: boolean?, DisableCollapsing: boolean?) -> Groupbox,
    AddLeftTabbox: (self: Page, Name: string?) -> Tabbox,
    AddRightTabbox: (self: Page, Name: string?) -> Tabbox,
}

export type SubTab = Page & {
    Name: string,
    IconName: any,
    Show: (self: SubTab) -> (),
    SetSubtitle: (self: SubTab, Text: string) -> (),
}

export type Tab = Page & {
    Name: string,
    IconName: any,
    SubTabs: { SubTab },
    ActiveSubTab: SubTab?,
    Show: (self: Tab) -> (),
    SetBadge: (self: Tab, Val: (string | number)?) -> (),
    AddPage: (self: Tab, NameOrInfo: string | CategoryOptions, Icon: (string | number)?, Subtitle: string?) -> SubTab,
    AddSubTab: (self: Tab, NameOrInfo: string | CategoryOptions, Icon: (string | number)?, Subtitle: string?) -> SubTab,
    AddCategory: (self: Tab, NameOrInfo: string | CategoryOptions, Icon: (string | number)?, Subtitle: string?) -> SubTab,
    SetPageStyle: (self: Tab, Style: "Default" | "IconOnly" | "TextOnly" | string) -> (),
}

export type Window = {
    Frame: Frame,
    Tabs: { Tab },
    ActiveTab: Tab?,
    AddSidebarSection: (self: Window, Title: string) -> Frame,
    AddTab: (self: Window, NameOrInfo: string | TabOptions, Icon: (string | number)?, Description: string?) -> Tab,
    AddSettingsTab: (self: Window, Info: { Name: string?, Section: string?, Icon: (string | number)?, ThemeManager: any?, SaveManager: any? }?) -> Tab,
    AddDialog: (self: Window, Idx: string, Info: DialogOptions) -> { Dismiss: (self: any) -> (), Destroy: (self: any) -> () },
    SetTitle: (self: Window, Title: string) -> (),
    SetFooter: (self: Window, Footer: string) -> (),
    SetProfile: (self: Window, Profile: WindowProfileOptions & { Anonymous: boolean? }) -> (),
    SetAnonymous: (self: Window, Enabled: boolean) -> (),
    SetPageStyle: (self: Window, Style: "Default" | "IconOnly" | "TextOnly" | string) -> (),
    SetBackgroundImage: (self: Window, Image: string | number) -> (),
}

export type Library = {
    LocalPlayer: Player,
    ScreenGui: ScreenGui,
    Window: Window?,
    Toggled: boolean,
    Unloaded: boolean,
    ForceCheckbox: boolean,
    ToggleKeybind: any,
    Scheme: Scheme,
    Toggles: { [string]: Toggle },
    Options: { [string]: any },
    Modules: { [string]: Module },
    Labels: { [string]: Label },
    Buttons: { Button },
    Tabs: { [string]: Tab },
    KeybindFrame: Frame?,
    KeybindContainer: Frame?,
    KeybindMenu: any,
    ImageManager: any,

    CreateWindow: (self: Library, Info: WindowOptions?) -> Window,
    CreateLoading: (self: Library, Info: LoadingOptions?) -> LoadingCard,
    Toggle: (self: Library, State: boolean?) -> (),
    Unload: (self: Library) -> (),
    OnUnload: (self: Library, Callback: () -> ()) -> (),
    GiveSignal: (self: Library, Connection: RBXScriptConnection) -> RBXScriptConnection,
    Notify: (self: Library, InfoOrText: NotifyOptions | string, Time: number?, SoundId: (string | number)?, Volume: number?) -> { Destroy: () -> () },
    SetNotifySide: (self: Library, Side: string) -> (),
    SetWatermark: (self: Library, Text: string) -> (),
    SetWatermarkVisibility: (self: Library, Visible: boolean) -> (),
    AddDraggableLabel: (self: Library, Idx: string | DraggableLabelOptions, Info: DraggableLabelOptions?) -> DraggableLabel,
    SetFloatingToggleVisible: (self: Library, Visible: boolean) -> (),
    SetGlow: (self: Library, Enabled: boolean) -> (),
    SetHoverOutline: (self: Library, Enabled: boolean) -> (),
    SetDPIScale: (self: Library, Scale: number) -> (),
    SetCornerRadius: (self: Library, Radius: number) -> (),
    SetBlur: (self: Library, Enabled: boolean, Strength: string?) -> (),
    SetBlurStrength: (self: Library, Strength: string) -> (),
    SetBlurIntensity: (self: Library, Intensity: number) -> (),
    IsUIBlurSupported: (self: Library) -> boolean,
    SetFont: (self: Library, FontFace: Enum.Font | Font) -> (),
    SetBackgroundImage: (self: Library, Image: string | number) -> (),
    UpdateColorsUsingRegistry: (self: Library, Instant: boolean?) -> (),
    UpdateDependencyBoxes: (self: Library) -> (),
    DropdownDivider: (self: Library, Title: string?) -> any,
}

return nil
