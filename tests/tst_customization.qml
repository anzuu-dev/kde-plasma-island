pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../contents/ui"

TestCase {
    name: "Customization"
    when: windowShown

    Component { id: appearancePage; ConfigAppearance { width: 640; height: 720 } }
    Component { id: effectsPage; ConfigEffects { width: 640; height: 720 } }
    Component {
        id: motionComponent
        IslandMotion { systemDuration: 200 }
    }

    Component { id: generalPage; ConfigGeneral { width: 640; height: 720 } }
    function test_deferredLocation() {
        const page = createTemporaryObject(generalPage, this)
        const sync = findChild(page, "generalSync")
        sync.config = {weatherLocation: "Old"}
        page.cfg_weatherLocation = "Old"
        tryVerify(() => sync._ready)
        page.cfg_weatherLocation = "New"
        verify(page.unsavedChanges)
        compare(sync.config.weatherLocation, "Old")
        page.saveConfig()
        compare(sync.config.weatherLocation, "New")
        verify(!page.unsavedChanges)
    }

    function test_presets() {
        const page = createTemporaryObject(appearancePage, this)
        verify(page)
        wait(30)
        const tokyo = page.presets.find(preset => preset.label === "Tokyo Night")
        verify(tokyo && page.matchesPreset(tokyo))
        page.cfg_widgetScale = 1.25
        page.cfg_albumAccent = true
        compare(page.presets.length, 8)
        for (const preset of page.presets) {
            page.applyPreset(preset)
            verify(page.matchesPreset(preset))
            compare(page.cfg_widgetScale, 1.25)
            verify(page.cfg_albumAccent)
            page.cfg_surfaceShadow = !page.cfg_surfaceShadow
            verify(!page.matchesPreset(preset))
        }
        page.applyPreset(page.presets[6])
        compare(page.cfg_pillBackground, "#000000")
        compare(page.cfg_pillOpacity, 1)
        verify(!page.cfg_surfaceShadow && !page.cfg_surfaceGradient && !page.cfg_surfaceBorder)
        page.applyPreset(page.presets[7])
        compare(page.cfg_themeMode, "system")
        compare(page.cfg_pillBackground, "#000000")
        verify(page.unsavedChanges)
        page.saveConfig()
        verify(!page.unsavedChanges)
    }

    function test_effectOptions() {
        const page = createTemporaryObject(effectsPage, this)
        verify(page)
        wait(30)
        compare(page.cfg_indicatorSeconds, 2)
        page.cfg_indicatorSeconds = 15
        compare(page.cfg_indicatorSeconds, 8)
        page.cfg_indicatorSeconds = 0
        compare(page.cfg_indicatorSeconds, 1)
        page.cfg_animationSpeed = 150
        page.cfg_waveformStyle = 2
        page.cfg_animationsEnabled = false
        verify(page.cfg_dynamicIsland)
        page.cfg_animationsEnabled = true
        compare(page.cfg_animationSpeed, 150)
        compare(page.cfg_waveformStyle, 2)
        page.cfg_volumeIndicator = false
        page.cfg_dynamicIsland = false
        page.cfg_dynamicIsland = true
        verify(!page.cfg_volumeIndicator && page.cfg_chargingIndicator)
        verify(page.unsavedChanges)
        page.saveConfig()
        verify(!page.unsavedChanges)
    }

    function test_motionDefaultsAndOverrides() {
        const motion = createTemporaryObject(motionComponent, this, {config: {powerSavingMode: 2}})
        verify(motion.enabled && motion.mediaTransitions && motion.popupTransitions)
        verify(motion.scrollTitles && motion.waveform && motion.hoverEffects)
        compare(motion.easing, Easing.OutCubic)
        motion.config = {powerSavingMode: 2, animationStyle: 1, mediaTransitions: false,
                         popupTransitions: false, hoverEffects: false, showWaveform: false}
        verify(motion.enabled && motion.scrollTitles)
        verify(!motion.waveform && !motion.hoverEffects && !motion.mediaTransitions && !motion.popupTransitions)
        compare(motion.spatialEasing, Easing.OutBack)
        verify(motion.easing !== Easing.OutBack)
        motion.config = {powerSavingMode: 2, animationStyle: 2, scrollTitles: false}
        verify(!motion.scrollTitles && motion.waveform)
        compare(motion.easing, Easing.Linear)
        motion.config = {powerSavingMode: 1, showWaveform: true, popupTransitions: true}
        verify(!motion.enabled && !motion.waveform && !motion.popupTransitions)
    }
}
