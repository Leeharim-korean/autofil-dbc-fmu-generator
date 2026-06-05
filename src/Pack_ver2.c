#include "Pack_ver2.h"

int Pack_4Byte_and_Reserved(int tx_flag, int *sof, int *id, int *fd, int *dlc, int data, unsigned char* output)
{
    if(tx_flag == 1)
    {
        *sof = 1;
        Data_to_ASCII_4Byte(data, output);
        output[11] = 58;
        Data_to_ASCII_4Byte_Reserved(&output[12]);

    }
    else
    {
        *sof = 0;
        *id = 0;
        *fd = 0;
        *dlc = 0;
        output[0] = 0;
    }

    return 0;
}

int Pack_8Byte(int tx_flag, int *sof, int *id, int *fd, int *dlc, long long int data, unsigned char* output)
{
    if(tx_flag == 1)
    {
        int data_MSB = data >> 32;
        int data_LSB = data & 0xffffffff;

        *sof = 1;
        Data_to_ASCII_4Byte(data_MSB, output);
        output[11] = 58;
        Data_to_ASCII_4Byte(data_LSB, &output[12]);
    }
    else
    {
        *sof = 0;
        *id = 0;
        *fd = 0;
        *dlc = 0;
        output[0] = 0;
    }

    return 0;
}

int Pack_4Bytes(int tx_flag, int *sof, int *id, int *fd, int *dlc, int data1, int data2, unsigned char* output)
{
    if(tx_flag == 1)
    {
        *sof = 1;
        Data_to_ASCII_4Byte(data1, output);
        output[11] = 58;
        Data_to_ASCII_4Byte(data2, &output[12]);
    }
    else
    {
        *sof = 0;
        *id = 0;
        *fd = 0;
        *dlc = 0;
        output[0] = 0;
    }

    return 0;
}

int Pack_2Bytes(int tx_flag, int *sof, int *id, int *fd, int *dlc, int data1, int data2, int data3, int data4, unsigned char* output)
{
    if(tx_flag == 1)
    {
        *sof = 1;
        Data_to_ASCII_2Byte(data1, output);         // 0 1 (2) 3 4
        output[5] = 58;
        Data_to_ASCII_2Byte(data2, &output[6]);     // 6 7 (8) 9 10
        output[11] = 58;
        Data_to_ASCII_2Byte(data3, &output[12]);    // 12 13 (14) 15 16
        output[17] = 58;
        Data_to_ASCII_2Byte(data4, &output[18]);    // 18 19 (20) 21 22
    }
    else
    {
        *sof = 0;
        *id = 0;
        *fd = 0;
        *dlc = 0;
        output[0] = 0;
    }

    return 0;
}

int Data_to_ASCII_4Byte(int data, unsigned char* output)
{
    int ret=0;
    int data_MSB, data_LSB;

    data_MSB = data >> 16;
    data_LSB = data & 0xffff;

    Data_to_ASCII_2Byte(data_MSB, output);
    output[5] = 58;
    Data_to_ASCII_2Byte(data_LSB, &output[6]);

    return ret;
}

void Data_to_ASCII_2Byte(int data, unsigned char* output)
{
    output[2] = 58;

    output[0] = DEC2HEX( data >> 12 );
    output[1] = DEC2HEX( (data & 0xfff) >> 8 );
    output[3] = DEC2HEX( (data & 0xff) >> 4 );
    output[4] = DEC2HEX( data & 0xf );
}

void Data_to_ASCII_4Byte_Reserved(unsigned char* output)
{
    Data_to_ASCII_2Byte_Reserved(output);
    output[5] = 58;
    Data_to_ASCII_2Byte_Reserved(&output[6]);
}

void Data_to_ASCII_2Byte_Reserved(unsigned char* output)
{
    output[2] = 58;

    output[0] = DEC2HEX( 15 );
    output[1] = DEC2HEX( 15 );
    output[3] = DEC2HEX( 15 );
    output[4] = DEC2HEX( 15 );
}