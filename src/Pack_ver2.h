#ifndef _Pack_VER2_H_
#define _Pack_VER2_H_

#define DEC2HEX(a) ( ((a) > 9) ? ((a) + 87) : ((a) + 48) )

// extern int pack_tx_flag;

int Pack_4Byte_and_Reserved(int tx_flag, int *sof, int *id, int *fd, int *dlc, int data, unsigned char* output);
int Pack_8Byte(int tx_flag, int *sof, int *id, int *fd, int *dlc, long long int data, unsigned char* output);
int Pack_4Bytes(int tx_flag, int *sof, int *id, int *fd, int *dlc, int data1, int data2, unsigned char* output);
int Pack_2Bytes(int tx_flag, int *sof, int *id, int *fd, int *dlc, int data1, int data2, int data3, int data4, unsigned char* output);
int Data_to_ASCII_4Byte(int data, unsigned char* output);
void Data_to_ASCII_2Byte(int data, unsigned char* output);
void Data_to_ASCII_4Byte_Reserved(unsigned char* output);
void Data_to_ASCII_2Byte_Reserved(unsigned char* output);

#endif