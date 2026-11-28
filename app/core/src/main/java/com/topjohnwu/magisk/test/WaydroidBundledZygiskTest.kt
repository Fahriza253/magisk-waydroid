package com.topjohnwu.magisk.test

import androidx.annotation.Keep
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.topjohnwu.magisk.core.WaydroidTarget
import com.topjohnwu.superuser.ShellUtils
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.BeforeClass
import org.junit.Test
import org.junit.runner.RunWith

@Keep
@RunWith(AndroidJUnit4::class)
class WaydroidBundledZygiskTest : TestCommon {

    private var hadMarker = false

    companion object {
        @BeforeClass
        @JvmStatic
        fun before() = TestCommon.prerequisite()
    }

    @After
    fun restoreMarker() {
        if (hadMarker) return
        ShellUtils.fastCmd("rm -f ${WaydroidTarget.MARKER_PATH}")
    }

    @Test
    fun bundledRouteInactiveWithoutMarker() {
        ShellUtils.fastCmd("rm -f ${WaydroidTarget.MARKER_PATH}")
        val route = ShellUtils.fastCmd("magisk --bundled-zygisk-route").trim()
        assertEquals("Bundled route should be off without Waydroid marker", "0", route)
    }

    @Test
    fun bundledRouteFollowsMarkerAndZygiskSetting() {
        val marker = WaydroidTarget.MARKER_PATH
        hadMarker = ShellUtils.fastCmd("test -f $marker && echo 1").trim() == "1"
        ShellUtils.fastCmd(
            "mkdir -p /data/adb",
            "printf 'version=1\\n' > $marker",
            "chmod 600 $marker",
        )
        val zygiskSetting = ShellUtils.fastCmd(
            "magisk --sqlite \"select value from settings where key='zygisk' limit 1\""
        ).trim().substringAfter("value=").ifEmpty { "0" }

        ShellUtils.fastCmd(
            "magisk --sqlite \"insert or replace into settings (key,value) values('zygisk','1')\""
        )
        val routeOn = ShellUtils.fastCmd("magisk --bundled-zygisk-route").trim()
        assertEquals(
            "Waydroid marker + Zygisk setting should select Bundled Zygisk routing",
            "1",
            routeOn,
        )

        ShellUtils.fastCmd(
            "magisk --sqlite \"insert or replace into settings (key,value) values('zygisk','0')\""
        )
        val routeOff = ShellUtils.fastCmd("magisk --bundled-zygisk-route").trim()
        assertEquals("Zygisk off should disable bundled route", "0", routeOff)

        if (zygiskSetting.isNotEmpty()) {
            ShellUtils.fastCmd(
                "magisk --sqlite \"insert or replace into settings (key,value) values('zygisk','$zygiskSetting')\""
            )
        }
    }
}