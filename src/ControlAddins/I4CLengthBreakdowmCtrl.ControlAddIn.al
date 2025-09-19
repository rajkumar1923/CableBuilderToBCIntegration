controladdin I4CLengthBreakdownCtrl
{
    RequestedHeight = 180;
    RequestedWidth = 314;

    StartupScript = 'src/javascript/I4CLengthBreakdown.js';
    StyleSheets = 'src/css/I4CLengthBreakdown.css';

    procedure SetData(Data: Text); // called from AL to push JSON/text to JS
    event ControlAddInReady();
}