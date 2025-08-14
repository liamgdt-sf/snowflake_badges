# Import python packages
import streamlit as st

from snowflake.snowpark.context import get_active_session
from snowflake.snowpark.functions import col , when_matched, lit


# Write directly to the app
st.title(f":cup_with_straw: Pending Smoothie Orders :cup_with_straw:")
st.write(
  """Orders that need to be filled.
  """
)

session = get_active_session()

my_dataframe = session.table('smoothies.public.orders'
                            ).filter(col('ORDER_FILLED')==0).collect()
# st.dataframe(data=my_dataframe , use_container_width=True)

if my_dataframe:
    
    # Converts Dataframe into an UI editable dataframe
    editable_df = st.data_editor(my_dataframe , use_container_width=True
                                 , disabled = (1,3,4) , hide_index=True)
    
    # st.dataframe(data=editable_df , use_container_width=True)
    
    submitted = st.button('Submit')
    
    if submitted:
    
        og_dataset = session.table('smoothies.public.orders')
        edited_dataset = session.create_dataframe(editable_df)
        # edited_dataset = edited_dataset.filter(col('order_filled') == 1)
   
        try:
            # session.sql('BEGIN;')
            merged_df = og_dataset.merge(edited_dataset 
                             ,((og_dataset['order_uid'] == edited_dataset['ORDER_UID'])  &(edited_dataset['ORDER_FILLED'] == lit(1)))
                             ,[when_matched().update({'ORDER_FILLED': edited_dataset['ORDER_FILLED']})]
                            )

            num_updates = merged_df.rows_updated

            if num_updates:
                st.success(f' {num_updates} Order(s) completed' , icon='👍')
                x = [i.as_dict() for i in a]
                st.write('### Updated')
                for order_completed in x:
                    st.write(order_completed)

            
            
        except Exception as e:
            # st.write(f'Something went wrong\n {e}')
            st.error(f'Something went wrong\n {e}')
else:
    st.info('There are no pending orders right now')








