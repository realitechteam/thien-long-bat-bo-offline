package services

import "golang.org/x/text/encoding/simplifiedchinese"

// PacketDataReader 用于读取[]byte数据的工具
type PacketDataReader struct {
	binaryData []byte
	offset     int
}

// NewPacketDataReader 初始化读取[]byte数据的工具
func NewPacketDataReader(binaryData []byte) *PacketDataReader {
	return &PacketDataReader{binaryData: binaryData}
}

// at 安全读取指定下标的字节, 越界时返回0 (兼容不同版本客户端的短数据包, 避免panic)
func (r *PacketDataReader) at(i int) byte {
	if i < 0 || i >= len(r.binaryData) {
		return 0
	}
	return r.binaryData[i]
}

// ReadByteValue 读取一个字节
func (r *PacketDataReader) ReadByteValue() byte {
	v := r.at(r.offset)
	r.offset++
	return v
}

// ReadUint16 读取两个字节,转换为unit16
func (r *PacketDataReader) ReadUint16() uint16 {
	hi := r.at(r.offset)
	lo := r.at(r.offset + 1)
	r.offset += 2
	return (uint16(hi) << 8) + uint16(lo)
}

// ReadLeUint16 以小端序读取两个字节,转换为unit16
func (r *PacketDataReader) ReadLeUint16() uint16 {
	lo := r.at(r.offset)
	hi := r.at(r.offset + 1)
	r.offset += 2
	return uint16(lo) + (uint16(hi) << 8)
}

// ReadInt 读取4个字节,转换为int
func (r *PacketDataReader) ReadInt() int {
	var targetValue int
	for i := 0; i < 4; i++ {
		tmpValue := int(r.at(r.offset))
		r.offset++
		if i < 3 {
			tmpValue <<= uint((3 - i) * 8)
		}
		targetValue += tmpValue
	}
	return targetValue
}

// ReadLeInt 以小端序读取一个int值
func (r *PacketDataReader) ReadLeInt() int {
	var targetValue int
	for i := 0; i < 4; i++ {
		tmpValue := int(r.at(r.offset))
		r.offset++
		if i > 0 {
			tmpValue <<= uint(i * 8)
		}
		targetValue += tmpValue
	}
	return targetValue
}

// ReadBytes 读取一部分字节 (越界部分以0填充, 返回副本)
func (r *PacketDataReader) ReadBytes(n int) []byte {
	if n < 0 {
		n = 0
	}
	out := make([]byte, n)
	for i := 0; i < n; i++ {
		out[i] = r.at(r.offset + i)
	}
	r.offset += n
	return out
}

// ReadGbkString 读取GBK字符串
func (r *PacketDataReader) ReadGbkString(n int) []byte {
	gbkData := r.ReadBytes(n)
	gbkDecoder := simplifiedchinese.GBK.NewDecoder()
	strData, err := gbkDecoder.Bytes(gbkData)
	if err != nil {
		//解码失败
		strData = []byte("?")
	}
	return strData
}

// Skip 跳过一部分字节
func (r *PacketDataReader) Skip(n int) {
	r.offset += n
}
