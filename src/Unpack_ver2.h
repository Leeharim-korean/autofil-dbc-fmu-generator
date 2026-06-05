#ifndef _UNPACK_VER2_H_
#define _UNPACK_VER2_H_

#define HEX2DEC(a) ( ((a) > 96) ? ((a) - 87) : ((a) - 48) )

void Unpack_8byte(int sof, int expected_id, int input_id, int FD, int dlc, unsigned char* data, int* out_flag, long long int* output1);
void Unpack_4bytes(int sof, int expected_id, int input_id, int FD, int dlc, unsigned char* data, int* out_flag, int* output1, int* output2);
void Unpack_2bytes(int sof, int expected_id, int input_id, int FD, int dlc, unsigned char* data, int* out_flag, int* output1, int* output2, int* output3, int* output4);

#endif