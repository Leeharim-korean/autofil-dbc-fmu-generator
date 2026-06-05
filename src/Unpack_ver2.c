#include "Unpack_ver2.h"
#include "string.h"

void Unpack_8byte(int sof, int expected_id, int input_id, int FD, int dlc, unsigned char* data, int* out_flag, long long int* output1)
{
    int length;
    long long int temp_data=0;

    if( dlc > FD*56 + 8 )
        *out_flag = 0; // CAN & CAN FD dlc error

    length = strlen(data);  // include ':'

    // Format error check
    for(int i = 0; i<length; i++){
        if(i%3 == 2){
            if(data[i] != 58) 
                *out_flag = 0; 
        }
        else{
            if( (data[i] < 48) || ((data[i] > 57) && (data[i] < 97)) || (data[i] > 102) )
                *out_flag = 0; 
        }
    }

    if( ( 0 == sof ) || ( input_id != expected_id ) )
    {
        *out_flag = 0; 
        *output1 = 0;
    }
    else
    {
        temp_data += (HEX2DEC(data[0])) << 60;
        temp_data += (HEX2DEC(data[1])) << 56;
        temp_data += (HEX2DEC(data[3])) << 52;
        temp_data += (HEX2DEC(data[4])) << 48;
        temp_data += (HEX2DEC(data[6])) << 44;
        temp_data += (HEX2DEC(data[7])) << 40;
        temp_data += (HEX2DEC(data[9])) << 36;
        temp_data += (HEX2DEC(data[10])) << 32;
        temp_data += (HEX2DEC(data[12])) << 28;
        temp_data += (HEX2DEC(data[13])) << 24;
        temp_data += (HEX2DEC(data[15])) << 20;
        temp_data += (HEX2DEC(data[16])) << 16;
        temp_data += (HEX2DEC(data[18])) << 12;
        temp_data += (HEX2DEC(data[19])) << 8;
        temp_data += (HEX2DEC(data[21])) << 4;
        temp_data += (HEX2DEC(data[22]));
        
        *out_flag = 1; 
        *output1 = temp_data;
    }
}

void Unpack_4bytes(int sof, int expected_id, int input_id, int FD, int dlc, unsigned char* data, int* out_flag, int* output1, int* output2)
{
    int length;
    int temp_data1=0;
    int temp_data2=0;

    if( dlc > FD*56 + 8 )
        *out_flag = 0; // CAN & CAN FD dlc error

    length = strlen(data);  // include ':'

    // Format error check
    for(int i = 0; i<length; i++){
        if(i%3 == 2){
            if(data[i] != 58) 
                *out_flag = 0; 
        }
        else{
            if( (data[i] < 48) || ((data[i] > 57) && (data[i] < 97)) || (data[i] > 102) )
                *out_flag = 0; 
        }
    }

    if( ( 0 == sof ) || ( input_id != expected_id ) )
    {
        *out_flag = 0; 
        *output1 = 0;
        *output2 = 0;
    }
    else
    {
        temp_data1 += (HEX2DEC(data[0])) << 28;
        temp_data1 += (HEX2DEC(data[1])) << 24;
        temp_data1 += (HEX2DEC(data[3])) << 20;
        temp_data1 += (HEX2DEC(data[4])) << 16;
        temp_data1 += (HEX2DEC(data[6])) << 12;
        temp_data1 += (HEX2DEC(data[7])) << 8;
        temp_data1 += (HEX2DEC(data[9])) << 4;
        temp_data1 += (HEX2DEC(data[10]));
        
        temp_data2 += (HEX2DEC(data[12])) << 28;
        temp_data2 += (HEX2DEC(data[13])) << 24;
        temp_data2 += (HEX2DEC(data[15])) << 20;
        temp_data2 += (HEX2DEC(data[16])) << 16;
        temp_data2 += (HEX2DEC(data[18])) << 12;
        temp_data2 += (HEX2DEC(data[19])) << 8;
        temp_data2 += (HEX2DEC(data[21])) << 4;
        temp_data2 += (HEX2DEC(data[22]));
        
        *out_flag = 1; 
        *output1 = temp_data1;
        *output2 = temp_data2;
    }
}

void Unpack_2bytes(int sof, int expected_id, int input_id, int FD, int dlc, unsigned char* data, int* out_flag, int* output1, int* output2, int* output3, int* output4)
{
    int length;
    int temp_data1=0;
    int temp_data2=0;
    int temp_data3=0;
    int temp_data4=0;

    if( dlc > FD*56 + 8 )
        *out_flag = 0; // CAN & CAN FD dlc error

    length = strlen(data);  // include ':'

    // Format error check
    for(int i = 0; i<length; i++){
        if(i%3 == 2){
            if(data[i] != 58) 
                *out_flag = 0; 
        }
        else{
            if( (data[i] < 48) || ((data[i] > 57) && (data[i] < 97)) || (data[i] > 102) )
                *out_flag = 0; 
        }
    }

    if( ( 0 == sof ) || ( input_id != expected_id ) )
    {
        *out_flag = 0; 
        *output1 = 0;
        *output2 = 0;
        *output3 = 0;
        *output4 = 0;
    }
    else
    {
        temp_data1 += (HEX2DEC(data[0])) << 12;
        temp_data1 += (HEX2DEC(data[1])) << 8;
        temp_data1 += (HEX2DEC(data[3])) << 4;
        temp_data1 += (HEX2DEC(data[4]));

        temp_data2 += (HEX2DEC(data[6])) << 12;
        temp_data2 += (HEX2DEC(data[7])) << 8;
        temp_data2 += (HEX2DEC(data[9])) << 4;
        temp_data2 += (HEX2DEC(data[10]));
        
        temp_data3 += (HEX2DEC(data[12])) << 12;
        temp_data3 += (HEX2DEC(data[13])) << 8;
        temp_data3 += (HEX2DEC(data[15])) << 4;
        temp_data3 += (HEX2DEC(data[16]));

        temp_data4 += (HEX2DEC(data[18])) << 12;
        temp_data4 += (HEX2DEC(data[19])) << 8;
        temp_data4 += (HEX2DEC(data[21])) << 4;
        temp_data4 += (HEX2DEC(data[22]));
        
        *out_flag = 1; 
        *output1 = temp_data1;
        *output2 = temp_data2;
        *output3 = temp_data3;
        *output4 = temp_data4;
    }
}