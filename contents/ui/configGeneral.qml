import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// A plasmoid config page is already hosted inside Plasma's own scrollable page,
// so the root must be the layout itself. Wrapping it in a KCM page nests a
// second page and Qt reports "Created graphical object was not placed in the
// graphics scene", leaving the dialog blank.
Kirigami.FormLayout {
    id: page

    property alias cfg_refreshInterval: refreshSpin.value
    property alias cfg_historyDays: historySpin.value
    property alias cfg_notifyThreat: threatCheck.checked
    property alias cfg_notifyProtection: protectionCheck.checked
    property alias cfg_notifyDefinitions: definitionsCheck.checked
    property alias cfg_showBadge: badgeCheck.checked
    property string cfg_defaultScope

    // The config dialog places the page flush against the title bar, so a
    // spacer row keeps the first control from touching it.
    Item {
        Layout.preferredHeight: Kirigami.Units.largeSpacing
    }

        QQC2.SpinBox {
            id: refreshSpin
            Kirigami.FormData.label: i18n("Refresh every:")
            from: 10
            to: 600
            stepSize: 10
            textFromValue: function (value) {
                return i18np("%1 second", "%1 seconds", value);
            }
            valueFromText: function (text) {
                return parseInt(text);
            }
        }

        QQC2.SpinBox {
            id: historySpin
            Kirigami.FormData.label: i18n("Keep activity for:")
            from: 7
            to: 365
            stepSize: 1
            textFromValue: function (value) {
                return i18np("%1 day", "%1 days", value);
            }
            valueFromText: function (text) {
                return parseInt(text);
            }
        }

        QQC2.ComboBox {
            leftPadding: 10
            id: scopeCombo
            Kirigami.FormData.label: i18n("Default exclusion scope:")
            model: [i18n("Antivirus only"), i18n("Everything (incl. EDR)")]
            currentIndex: page.cfg_defaultScope === "global" ? 1 : 0
            onActivated: page.cfg_defaultScope = currentIndex === 1 ? "global" : "epp"
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Notifications")
        }

        QQC2.CheckBox {
            id: threatCheck
            text: i18n("When a threat is detected or quarantined")
        }

        QQC2.CheckBox {
            id: protectionCheck
            text: i18n("When real-time protection is turned off")
        }

        QQC2.CheckBox {
            id: definitionsCheck
            text: i18n("When security intelligence is more than 3 days old")
        }

        QQC2.CheckBox {
            id: badgeCheck
            text: i18n("Show a count badge on the panel icon")
        }
    }

    Item {
        Layout.fillHeight: true
    }
}