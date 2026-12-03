package com.soni.soni_sdk_demo

internal class StereoFileAudioBatch {
    companion object {
        const val PACKET_BYTES = 80
        private const val PACKETS_PER_BATCH = 10
    }

    private val data = ByteArray(PACKET_BYTES * PACKETS_PER_BATCH)
    private var size = 0
    private var fileName: String? = null
    private var pendingStopName: String? = null
    private var pendingStopIsCurrent = false

    fun start(name: String) {
        fileName = name
        size = 0
        pendingStopIsCurrent = false
    }

    fun requestStop(name: String) {
        pendingStopName = name
        pendingStopIsCurrent = fileName == name
    }

    fun add(packet: ByteArray): ByteArray? {
        if (fileName == null || packet.size != PACKET_BYTES) return null
        packet.copyInto(data, size)
        size += packet.size
        if (size < data.size) return null
        size = 0
        return data.copyOf()
    }

    fun finish(name: String?, status: Int, success: Boolean): ByteArray? {
        if ((status == 3 || status == 5) && pendingStopName != null &&
            (name == null || name == pendingStopName)) {
            val stopIsCurrent = pendingStopIsCurrent
            pendingStopName = null
            pendingStopIsCurrent = false
            if (!stopIsCurrent) return null
        }
        if (fileName == null || (name != null && name != fileName)) return null
        if (status == 5 && !success) return null

        val tail = if (size > 0 && (status == 0 || status == 3 || status == 5)) {
            data.copyOf(size)
        } else {
            null
        }
        fileName = null
        size = 0
        return tail
    }

    fun clear() {
        fileName = null
        size = 0
        pendingStopName = null
        pendingStopIsCurrent = false
    }
}
