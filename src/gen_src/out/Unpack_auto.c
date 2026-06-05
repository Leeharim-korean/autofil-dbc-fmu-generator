#include "Unpack_auto.h"
#include "string.h"

int pre_DoorLamp_data;
int pre_TurnLeftSignalLamp_data;

int DoorLamp_Unpack(int sof, int input_id, int FD, int dlc, unsigned char* data, int* output)
{
    int length;
    int ret=0;

    if( dlc > FD*56 + 8 )
        ret = 1; // CAN & CAN FD dlc error

    length = strlen(data);  // include ':'

    // Format error check
    for(int i = 0; i<length; i++){
        if(i%3 == 2){
            if(data[i] != 58) 
                ret = 1;
        }
        else{
            if( (data[i] < 48) || ((data[i] > 57) && (data[i] < 97)) || (data[i] > 102) )
                ret = 1;
        }
    }

    if( ( 0 == sof ) || ( input_id != DOORLAMP_ID ) )
    {
        ret = 1;
        *output = pre_DoorLamp_data;
    }
    else
    {
        pre_DoorLamp_data = 0;
        pre_DoorLamp_data += (HEX2DEC(data[0])) << 28;
        pre_DoorLamp_data += (HEX2DEC(data[1])) << 24;
        pre_DoorLamp_data += (HEX2DEC(data[3])) << 20;
        pre_DoorLamp_data += (HEX2DEC(data[4])) << 16;
        pre_DoorLamp_data += (HEX2DEC(data[6])) << 12;
        pre_DoorLamp_data += (HEX2DEC(data[7])) << 8;
        pre_DoorLamp_data += (HEX2DEC(data[9])) << 4;
        pre_DoorLamp_data += (HEX2DEC(data[10])) << 0;

        *output = pre_DoorLamp_data;
    }
 
    return ret;
}

int TurnLeftSignalLamp_Unpack(int sof, int input_id, int FD, int dlc, unsigned char* data, int* output)
{
    int length;
    int ret=0;

    if( dlc > FD*56 + 8 )
        ret = 1; // CAN & CAN FD dlc error

    length = strlen(data);  // include ':'

    // Format error check
    for(int i = 0; i<length; i++){
        if(i%3 == 2){
            if(data[i] != 58) 
                ret = 1;
        }
        else{
            if( (data[i] < 48) || ((data[i] > 57) && (data[i] < 97)) || (data[i] > 102) )
                ret = 1;
        }
    }

    if( ( 0 == sof ) || ( input_id != TURNLEFTSIGNALLAMP_ID ) )
    {
        ret = 1;
        *output = pre_TurnLeftSignalLamp_data;
    }
    else
    {
        pre_TurnLeftSignalLamp_data = 0;
        pre_TurnLeftSignalLamp_data += (HEX2DEC(data[0])) << 28;
        pre_TurnLeftSignalLamp_data += (HEX2DEC(data[1])) << 24;
        pre_TurnLeftSignalLamp_data += (HEX2DEC(data[3])) << 20;
        pre_TurnLeftSignalLamp_data += (HEX2DEC(data[4])) << 16;
        pre_TurnLeftSignalLamp_data += (HEX2DEC(data[6])) << 12;
        pre_TurnLeftSignalLamp_data += (HEX2DEC(data[7])) << 8;
        pre_TurnLeftSignalLamp_data += (HEX2DEC(data[9])) << 4;
        pre_TurnLeftSignalLamp_data += (HEX2DEC(data[10])) << 0;

        *output = pre_TurnLeftSignalLamp_data;
    }
 
    return ret;
}
