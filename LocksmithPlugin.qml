import QtQuick

// DMS exposes global settings for this surface. The lock creates its
// adapter only when Locksmith is selected as the password field style.
QtObject {
    required property string pluginId
    required property var pluginService
}
