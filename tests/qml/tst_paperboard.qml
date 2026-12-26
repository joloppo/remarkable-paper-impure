import QtQuick 2.15
import QtTest 1.2
import "../../build/paperboard-qa" as Paperboard

Rectangle {
    width: 1872
    height: 1404
    property QtObject ghostBuster: QtObject { function forceClearNow(reason) {} }
    Paperboard.Main { id: screen; anchors.fill: parent }

    TestCase {
        name: "PaperboardResponse"
        when: windowShown
        property var endpoint

        function initTestCase() {
            endpoint = findChild(screen, "paperboardEndpoint")
            verify(endpoint !== null)
            screen.screenMessages = [{id: "plan", session_id: "review", actions: []}]
        }

        // The relay must acknowledge a response before the tablet reports success.
        function test_acknowledgement() {
            screen.submitScreenAction({id: "review"}, "approve")
            compare(screen.toastText, "Sending response…")
            endpoint.messageReceived(107, "Response sent")
            compare(screen.toastText, "Response sent")
        }

        // Failed submissions must be visible even when the dashboard is hidden.
        function test_failure() {
            screen.submitScreenAction({id: "review"}, "revise")
            endpoint.messageReceived(103, "Response could not be sent")
            compare(screen.toastText, "Response could not be sent")
        }

        // Other action results must keep their distinct messages.
        function test_actions() {
            endpoint.messageReceived(107, "pin")
            compare(screen.toastText, "Pin changed")
            endpoint.messageReceived(107, "dismiss")
            compare(screen.toastText, "Card dismissed")
            endpoint.messageReceived(107, "screen_delete")
            compare(screen.toastText, "Screen dismissed")
        }
    }
}
