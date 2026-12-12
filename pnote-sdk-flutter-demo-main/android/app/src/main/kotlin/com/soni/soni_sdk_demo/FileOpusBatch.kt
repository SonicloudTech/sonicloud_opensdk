package com.soni.soni_sdk_demo

internal class FileOpusBatch {
    companion object {
        private const val PACKETS_PER_BATCH = 10
    }

    private val packets = ArrayList<ByteArray>(PACKETS_PER_BATCH)
    private var fileName: String? = null
    private var pendingStopName: String? = null
    private var pendingStopIsCurrent = false

    fun start(name: String) {
        fileName = name
        packets.clear()
        pendingStopIsCurrent = false
    }

    fun requestStop(name: String) {
        pendingStopName = name
        pendingStopIsCurrent = fileName == name
    }

    fun add(packet: ByteArray): List<ByteArray>? {
        if (fileName == null || packet.isEmpty()) return null
        packets.add(packet.copyOf())
        return if (packets.size == PACKETS_PER_BATCH) takePackets() else null
    }

    private fun takePackets(): List<ByteArray> = packets.toList().also { packets.clear() }

    fun finish(name: String?, status: Int, success: Boolean): List<ByteArray>? {
        if ((status == 3 || status == 5) && pendingStopName != null &&
            (name == null || name == pendingStopName)) {
            val stopIsCurrent = pendingStopIsCurrent
            pendingStopName = null
            pendingStopIsCurrent = false
            if (!stopIsCurrent) return null
        }
        if (fileName == null || (name != null && name != fileName)) return null
        if (status == 5 && !success) return null

        val tail = if (packets.isNotEmpty() && (status == 0 || status == 3 || status == 5)) {
            takePackets()
        } else {
            null
        }
        fileName = null
        packets.clear()
        return tail
    }

    fun clear() {
        fileName = null
        packets.clear()
        pendingStopName = null
        pendingStopIsCurrent = false
    }
}
