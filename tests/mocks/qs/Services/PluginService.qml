pragma Singleton
import QtQuick
QtObject {
    property var data:({})
    property int locksmithFieldAdapterVersion: 0
    property var availablePlugins:({locksmith:{type:"daemon",permissions:["settings_read","settings_write"]}})
    signal pluginDataChanged(string id)
    function loadPluginData(id,key,fallback) { return data[key] === undefined ? fallback : data[key]; }
    function savePluginData(id,key,value) { data=Object.assign({},data,{[key]:value}); pluginDataChanged(id); return true; }
}
